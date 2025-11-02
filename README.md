# NixOS Headless Configuration

A simple, automated NixOS configuration with flakes and Home Manager for headless servers.

## Default Setup

- **System**: NixOS with GRUB bootloader and latest kernel
- **User**: `admin` user with zsh shell and sudo access
- **Network**: NetworkManager, SSH server, firewall configured
- **Development**: Docker, Python, Node.js, Neovim
- **Shell**: ZSH with oh-my-zsh, custom theme, autosuggestions

## Quick Start

1. **Copy and customize config**:
   ```bash
   cp config.example.nix config.nix
   nano config.nix  # Edit hostname, user, timezone, etc.
   ```

2. **Run installation**:
   ```bash
   ./install.sh
   ```

3. **Reboot and enjoy**:
   ```bash
   sudo reboot
   ```

## Key Settings to Adjust

Edit `config.nix` before installation:

- `hostname` - System name
- `bootDevice` - Your disk (e.g. `/dev/sda`, `/dev/vda`) 
- `username` - Your username
- `timeZone` - Your timezone
- `keyboardLayout` - Keyboard layout
- `git.userName/userEmail` - Git settings
- `openssh.authorizedKeys.keys` - Your SSH keys

## That's it!

The install script handles everything else automatically.