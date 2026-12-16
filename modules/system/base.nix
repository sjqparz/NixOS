# Settings shared by every machine: system-level (NixOS) and user-level (Home Manager).
{ config, pkgs, username, ... }:
{
  # ---------- System level (NixOS) ----------
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;

  boot.kernelPackages = pkgs.linuxPackages_latest;
  nixpkgs.hostPlatform = "x86_64-linux";

  environment.systemPackages = with pkgs; [
    git
    wget
    btop
    fastfetch

    pavucontrol
    pulseaudio
    vlc
    ffmpeg-full
    feishin
    pywalfox-native

    remmina
    libreoffice
  ];

  hardware.bluetooth.enable = true;
  services.tuned.enable = true;
  services.upower.enable = true;

  # Enable networking
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  security.pki.certificateFiles = [ ../../caddy_root.crt ];
  
  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Make sure the leftover PulseAudio units can never start
  systemd.user.services.pulseaudio.enable = false;
  systemd.user.sockets.pulseaudio.enable = false;

  # Clients shouldn't try to spawn a pulseaudio daemon
  environment.etc."pulse/client.conf".text = "autospawn = no\n";

  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [ "networkmanager" "wheel" ];
    shell = pkgs.zsh;
  };

  programs.zsh.enable = true;
  environment.pathsToLink = [ "/share/zsh" ];

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];

  #Automatic garbage collector and optimiser
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 10d";
  };

  nix.optimise.automatic = false;
  systemd.services.nix-gc.onSuccess = [ "nix-optimise.service" ];


  #APPS--------------------------------------------

  programs.firefox = {
    enable = true;
    languagePacks = [ "en-US" ];

    policies = {
      DisableTelemetry   = true;
      DisableFormHistory = true;
      DisplayMenuBar     = "never";
      OfferToSaveLogins  = false;

      ExtensionSettings = let
        moz = short: "https://addons.mozilla.org/firefox/downloads/latest/${short}/latest.xpi";
      in {
        # Keys must be the add-on IDs (see about:support in Firefox), not nicknames.
        "uBlock0@raymondhill.net" = {
          install_url       = moz "ublock-origin";
          installation_mode = "force_installed";
          updates_disabled  = true;
        };

        "{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
          install_url       = moz "bitwarden-password-manager";
          installation_mode = "force_installed";
          updates_disabled  = true;
        };

        "pywalfox@frewacom.org" = {
          install_url       = moz "pywalfox";
          installation_mode = "force_installed";
          updates_disabled  = true;
        };
      };
    };
  };

  # ---------- User level (Home Manager) ----------
  home-manager.users.${username} = { config, pkgs, ... }: {
    home.stateVersion = "26.11";

    home.pointerCursor = {
      enable = true;
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
      gtk.enable = true;
      x11.enable = true;
    };

    gtk = {
      enable = true;
      iconTheme = {
        package = pkgs.papirus-icon-theme;
        name = "Papirus-Dark";
      };
    };
    
    #Pywalfox DMS integration
    home.file.".cache/wal/colors.json" = {
      source = config.lib.file.mkOutOfStoreSymlink
        "${config.home.homeDirectory}/.cache/wal/dank-pywalfox.json";
      force = true;
    };

    #TERMINAL---------------------------------------
    programs.kitty = {
      enable = true;
      settings.background_opacity = "0.90";
      extraConfig = ''
        include dank-tabs.conf
        include dank-theme.conf
      '';
    };

    programs.zsh = {
      enable = true;
      enableCompletion = true;

      autosuggestion = {
        enable = true;
        strategy = [ "completion" "history" ];
      };
      syntaxHighlighting.enable = true;
      historySubstringSearch.enable = true;

      history = {
        size = 50000;
        save = 50000;
        ignoreAllDups = true;
        share = true;
      };

      shellAliases = {
        ll = "ls -lah";
        ".." = "cd ..";
        rebuild  = "sudo nixos-rebuild switch --flake /home/${username}/.config/nixos";
        build    = "sudo nixos-rebuild build --flake /home/${username}/.config/nixos";
        update   = "nix flake update --flake /home/${username}/.config/nixos";
        trashman = "sudo nix-collect-garbage --delete-older-than 10d";
        #ssh hermes = "kitty +kitten ssh sean@42.0.69.110";
      };

      #IDK WTF this is, some type of zsh compltetion settings? Thanks Claude!
      initContent = ''
        zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
        zstyle ':completion:*' menu select
        zstyle ':completion:*' list-colors "''${(s.:.)LS_COLORS}"
      '';
    };

    programs.starship = {
      enable = true;
      enableZshIntegration = true;
      presets = [ "nerd-font-symbols" ];
    };

    programs.vscodium = {
      enable = true;
      profiles.default = {
        extensions = with pkgs.vscode-extensions; [
          jeff-hykin.better-nix-syntax
          #danklinux.dms-theme
        ];
        userSettings = {
          "workbench.colorTheme" = "Dynamic Base16 DankShell";
        };
      };
    };
  };
}