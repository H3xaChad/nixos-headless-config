{ config, pkgs, userConfig, ... }:

{
  home = {
    username = userConfig.user.username;
    homeDirectory = "/home/${userConfig.user.username}";
    stateVersion = userConfig.system.stateVersion;
  };

  programs = {
    home-manager.enable = true;
    
    # ZSH configuration
    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
      
      oh-my-zsh = {
        enable = true;
        theme = "simple-headless";
        plugins = [
          "git" "kubectl" "encode64" "history"
        ];
        custom = "${config.home.homeDirectory}/.oh-my-zsh/custom";
      };
    };

    # Git configuration
    git = {
      enable = true;
      settings = {
        user = {
          name = userConfig.user.git.userName;
          email = userConfig.user.git.userEmail;
        };
        init.defaultBranch = "main";
        core.editor = "nvim";
        pull.rebase = false;
      };
    };

    # Development tools
    direnv = {
      enable = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;
    };

    neovim = {
      enable = true;
      defaultEditor = true;
    };

    btop = {
      enable = true;
      settings = {
        color_theme = "Default";
        theme_background = false;
        truecolor = true;
      };
    };
  };

  # Custom theme file (downloaded from GitHub via activation script)
  home.activation.downloadTheme = config.lib.dag.entryAfter ["writeBoundary"] ''
    $DRY_RUN_CMD mkdir -p ~/.oh-my-zsh/custom/themes
    if [[ ! -f ~/.oh-my-zsh/custom/themes/simple-headless.zsh-theme ]] || [[ $(find ~/.oh-my-zsh/custom/themes/simple-headless.zsh-theme -mtime +7) ]]; then
      $DRY_RUN_CMD ${pkgs.curl}/bin/curl -fsSL -o ~/.oh-my-zsh/custom/themes/simple-headless.zsh-theme \
        "https://raw.githubusercontent.com/H3xaChad/zsh-simple-headless-theme/main/simple-headless.zsh-theme"
    fi
  '';
}