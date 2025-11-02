# NixOS Headless Configuration - Example Configuration
# Copy this file to config.nix and customize for your environment
# This file contains all available options with their default values

let
  extraLocale = "en_US.UTF-8";
in
{
  system = {
    # NixOS state version - DO NOT CHANGE after installation!
    stateVersion = "25.05";    
    
    # Hostname
    hostname = "nixos-server";
    
    # Set to true for VMs, false for bare metal
    isVirtualMachine = false;

    # IMPORTANT: Change primary boot device to match your system!
    # Common values: /dev/sda /dev/nvme0n1 or /dev/vda for VMs
    bootDevice = "/dev/sda";

    # System timezone (use 'timedatectl list-timezones' to see all options)
    timeZone = "Europe/Berlin";
    
    # Console keyboard layout (use 'localectl list-keymaps' for options)
    keyboardLayout = "us";
    
    # System default locale / language
    defaultLocale = "en_US.UTF-8";
    
    # Additional locale settings (for currency, dates, etc.)
    extraLocales = {
      LC_ADDRESS = extraLocale;
      LC_IDENTIFICATION = extraLocale;
      LC_MEASUREMENT = extraLocale;
      LC_MONETARY = extraLocale;
      LC_NAME = extraLocale;
      LC_NUMERIC = extraLocale;
      LC_PAPER = extraLocale;
      LC_TELEPHONE = extraLocale;
      LC_TIME = extraLocale;
    };
  };

  networking = {
    firewall = {
      # TCP ports to allow through firewall
      allowedTCPPorts = [ 22 80 443 ];
      # UDP ports to allow through firewall  
      allowedUDPPorts = [ ];
    };
  };

  packages = {
    # Add custom packages here
    # IMPORTANT: Please take a look at the configuration.nix file first what packages are already included
    extra = [ 
      # "hollywood"
    ];
  };

  user = {
    username = "admin";
    description = "Admin";
    extraGroups = [ "networkmanager" "wheel" "docker" ];
    git = {
      userName = "Your Name";
      userEmail = "your.email@example.com";
    };
    # IMPORTANT: Password authentication is disabled by default, so adding this is mandatory
    openssh.authorizedKeys.keys = [
      # Add your SSH public keys here
      # "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI... your-email@example.com"
    ];
  };
}