{ config, pkgs, lib, userConfig, ... }:

{
  imports = lib.optionals (builtins.pathExists ./hardware-configuration.nix) [ ./hardware-configuration.nix ];

  # Boot configuration
  boot = {
    loader.grub = {
      enable = true;
      device = userConfig.system.bootDevice;
      useOSProber = false;
    };
    kernelPackages = pkgs.linuxPackages_latest;
  };

  # System configuration
  networking = {
    hostName = userConfig.system.hostname;
    networkmanager.enable = true;
    firewall = {
      allowedTCPPorts = userConfig.networking.firewall.allowedTCPPorts;
      allowedUDPPorts = userConfig.networking.firewall.allowedUDPPorts;
    };
  };

  # Localization
  time.timeZone = userConfig.system.timeZone;
  i18n = {
    defaultLocale = userConfig.system.defaultLocale;
    extraLocaleSettings = userConfig.system.extraLocales;
  };
  console.keyMap = userConfig.system.keyboardLayout;

  # User configuration
  users.users.${userConfig.user.username} = {
    isNormalUser = true;
    description = userConfig.user.description;
    extraGroups = userConfig.user.extraGroups;
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = userConfig.user.openssh.authorizedKeys.keys;
  };

  # System programs and services
  programs.zsh.enable = true;
  services.openssh.enable = true;
  
  # Virtualization
  virtualisation.docker = {
    enable = true;
    enableOnBoot = true;
  };

  # System packages
  environment.systemPackages = with pkgs; [
    # Core system tools
    git
    curl
    wget
    
    # Containerization
    docker
    docker-compose
    
    # Development tools
    python3
    nodejs
    uv
    neovim
    
    # System monitoring
    btop
    htop
    fastfetch
  ] ++ (userConfig.packages.extra or []);

  # VM host share (only for virtual machines)
  fileSystems."/mnt/hostshare" = lib.mkIf userConfig.system.isVirtualMachine {
    device = "hostshare";
    fsType = "9p";
    options = [ "trans=virtio" "version=9p2000.L" "rw" ];
  };

  nixpkgs.config.allowUnfree = true;
  system.stateVersion = userConfig.system.stateVersion;
}