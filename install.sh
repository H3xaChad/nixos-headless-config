#!/usr/bin/env bash
# NixOS Headless Configuration - VM Installation Script

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }

# Error handling
trap 'log_error "Script failed at line $LINENO. Exit code: $?"; exit 1' ERR

# Check requirements
check_requirements() {
    log_info "Checking requirements..."
    
    if [[ $EUID -eq 0 ]]; then
        log_error "Don't run as root - use sudo when needed"
        exit 1
    fi
    
    # Check if this is a NixOS system
    if [[ ! -f /etc/NIXOS ]] && [[ ! -f /etc/nixos/configuration.nix ]]; then
        log_error "This script is for NixOS only"
        log_info "Current system files:"
        ls -la /etc/ | grep -i nix || true
        log_info "If you're running this in a fresh NixOS installation, you may need to run nixos-generate-config first"
        exit 1
    fi
    
    # Check if we're in the right directory
    if [[ ! -f "$(pwd)/config.nix" ]]; then
        log_error "config.nix not found in current directory: $(pwd)"
        log_info "Available files in current directory:"
        ls -la "$(pwd)"
        log_error "Run this script from the nixos-headless-config directory"
        exit 1
    fi
    
    log_success "Requirements check passed"
}

# Enable flakes if needed
enable_flakes() {
    if ! nix --extra-experimental-features 'nix-command flakes' --help 2>/dev/null | grep -q "flake"; then
        log_info "Enabling Nix flakes..."
        sudo mkdir -p /etc/nix
        echo "experimental-features = nix-command flakes" | sudo tee -a /etc/nix/nix.conf
        log_success "Flakes enabled - you may need to restart your shell"
    else
        log_info "Nix flakes already enabled"
    fi
}

# Setup configuration directory
setup_config() {
    local config_dir="/etc/nixos"
    local source_dir="$(pwd)"
    
    log_info "Setting up configuration from $source_dir to $config_dir"
    
    # Backup existing configuration
    if [[ -d "$config_dir" ]]; then
        local backup_dir="/etc/nixos.backup.$(date +%Y%m%d_%H%M%S)"
        log_warning "Backing up existing configuration to $backup_dir"
        sudo mv "$config_dir" "$backup_dir"
    fi
    
    # Create the target directory
    sudo mkdir -p "$config_dir"
    
    # Copy only essential files for NixOS operation
    log_info "Copying essential configuration files..."
    sudo cp "$source_dir/config.nix" "$config_dir/"
    sudo cp "$source_dir/configuration.nix" "$config_dir/"
    sudo cp "$source_dir/home.nix" "$config_dir/"
    sudo cp "$source_dir/flake.nix" "$config_dir/"
    
    # Set proper ownership
    sudo chown -R root:root "$config_dir"
    
    log_success "Essential configuration files copied to $config_dir"
    log_info "Install script and other files remain in $source_dir for future use"
}

# Clean up existing dotfiles that might conflict with Home Manager
cleanup_dotfiles() {
    local username
    username=$(nix --extra-experimental-features 'nix-command flakes' eval --raw --impure --expr '(import ./config.nix).user.username' 2>/dev/null || echo "admin")
    local home_dir="/home/$username"
    
    if [[ -d "$home_dir" ]]; then
        log_info "Backing up existing dotfiles that might conflict with Home Manager..."
        
        # List of files that Home Manager might want to manage
        local dotfiles=(".zshrc" ".gitconfig" ".vimrc" ".bashrc")
        
        for file in "${dotfiles[@]}"; do
            if [[ -f "$home_dir/$file" ]]; then
                log_info "Backing up $home_dir/$file to $home_dir/$file.pre-nixos"
                sudo mv "$home_dir/$file" "$home_dir/$file.pre-nixos" || true
            fi
        done
        
        log_success "Dotfiles backup completed"
    else
        log_info "Home directory $home_dir doesn't exist yet - no dotfiles to backup"
    fi
}

# Generate hardware configuration
generate_hardware_config() {
    local hostname="$1"
    log_info "Generating hardware configuration for hostname: $hostname..."
    
    # Generate hardware config in the root directory (simplified structure)
    sudo nixos-generate-config --dir /etc/nixos/
    log_success "Hardware configuration generated"
}

# Build and apply configuration
build_system() {
    local hostname="$1"
    log_info "Building NixOS configuration..."
    log_info "Building configuration for hostname: $hostname"
    
    cd /etc/nixos
    
    # Validate flake now that hardware config exists
    log_info "Validating flake configuration..."
    if nix --extra-experimental-features 'nix-command flakes' flake check --no-build 2>/dev/null; then
        log_success "Flake validation passed"
    else
        log_warning "Flake validation failed, but continuing with build..."
    fi
    
    # Build the configuration with better error handling
    log_info "Running nixos-rebuild switch..."
    if sudo nixos-rebuild switch --flake ".#${hostname}" --show-trace; then
        log_success "NixOS configuration built and activated"
    else
        local exit_code=$?
        if [[ $exit_code -eq 4 ]]; then
            log_warning "Build completed with warnings (exit code 4)"
            log_info "This usually means some services failed to start, but the system configuration was applied"
        else
            log_error "Failed to build configuration with exit code: $exit_code"
            log_error "Check the output above for errors."
            exit 1
        fi
    fi
}

# Setup user password
setup_user() {
    local username
    username=$(nix --extra-experimental-features 'nix-command flakes' eval --raw --impure --expr '(import /etc/nixos/config.nix).user.username' 2>/dev/null || echo "admin")
    
    log_info "Setting up user: $username"
    
    if id "$username" &>/dev/null; then
        log_info "User $username already exists"
    else
        log_warning "User $username will be created on next boot"
    fi
    
    # Set password
    # echo
    # log_info "Please set a password for user $username:"
    # sudo passwd "$username" || log_warning "Password can be set later with: sudo passwd $username"
}

# Handle post-install tasks
post_install() {
    local username
    username=$(nix --extra-experimental-features 'nix-command flakes' eval --raw --impure --expr '(import /etc/nixos/config.nix).user.username' 2>/dev/null || echo "admin")
    
    log_info "Checking Home Manager status..."
    
    # Check if Home Manager service failed
    if systemctl is-failed "home-manager-$username.service" &>/dev/null; then
        log_warning "Home Manager service failed, attempting to fix..."
        
        # Try to restart the service
        log_info "Restarting Home Manager service..."
        if sudo systemctl restart "home-manager-$username.service"; then
            log_success "Home Manager service restarted successfully"
        else
            log_warning "Home Manager service still failing - this can be fixed after reboot"
            log_info "After reboot, run: sudo systemctl restart home-manager-$username.service"
        fi
    else
        log_success "Home Manager is working correctly"
    fi
}

# Main installation
main() {
    echo "========================================"
    echo "NixOS Headless Configuration Installer"
    echo "========================================"
    echo
    
    # Debug mode
    if [[ "${1:-}" == "--debug" ]]; then
        log_info "Debug mode enabled"
        set -x
    fi
    
    log_info "Starting installation process..."
    
    # Get hostname from source config.nix BEFORE any operations
    local hostname
    hostname=$(nix --extra-experimental-features 'nix-command flakes' eval --raw --impure --expr '(import ./config.nix).system.hostname' 2>/dev/null || echo "nixos-headless")
    log_info "Detected hostname from config.nix: $hostname"
    
    check_requirements
    enable_flakes
    setup_config
    generate_hardware_config "$hostname"
    cleanup_dotfiles
    build_system "$hostname"
    setup_user
    post_install
    
    echo
    echo "========================================"
    log_success "Installation completed!"
    echo "========================================"
    echo
    log_info "Next steps:"
    echo "  1. Reboot your system: sudo reboot"
    echo "  2. Log in with your configured user"
    echo "  3. Your zsh shell with custom theme will be ready!"
    echo
    log_info "To make changes:"
    echo "  1. Edit /etc/nixos/config.nix"
    echo "  2. Run: sudo nixos-rebuild switch --flake /etc/nixos"
    echo "  3. Or re-run this installer: $(pwd)/install.sh"
    echo
    log_info "Note: Some Home Manager warnings are normal on first install."
    log_info "If you see dotfile conflicts, they have been backed up with .pre-nixos extension."
    echo
}

main "$@"