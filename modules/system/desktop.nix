# Desktop base: common core + graphics/audio/consumer apps + Home Manager.
# Renamed from base.nix; headless machines use server.nix instead.
{ pkgs, username, release, ... }:
{
  # the shared core: nix settings, user, network, CA trust, GC ...
  imports = [
    ./common.nix
    # Spine every graphical host used to repeat one by one: the
    # home-manager plumbing (./home-manager.nix wires up the flake module
    # plus useGlobalPkgs/sharedModules) and the display manager. A host now
    # lists only what is truly its own (hardware, session, extra services).
    ./home-manager.nix
    ./sddm.nix
  ];

  # ---------- System level (NixOS) ----------
  environment.systemPackages = with pkgs; [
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

  # Identical on every desktop host, so declared once here instead of in
  # each hosts/<name>/default.nix: CUPS for printers/scanners, ALSA state
  # restore (keeps mixer levels across reboots under PipeWire), and a
  # hardware clock set to local time (dual-boot boxes).
  services.printing.enable = true;
  hardware.alsa.enablePersistence = true;
  time.hardwareClockInLocalTime = true;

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

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];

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
    # Rides the same release binding as system.stateVersion; they are still
    # two separate baselines (home-manager has its own release train, see
    # the URL in flake.nix), so check both when bumping.
    home.stateVersion = release;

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
      gtk2.force = true;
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
        hermessh = "kitty +kitten ssh sean@42.0.69.110";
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