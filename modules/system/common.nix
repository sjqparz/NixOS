# Core settings shared by every host.
# Don't import this directly in hosts/<name> — import desktop.nix or server.nix,
# which both pull it in and add their own baseline on top.
{ pkgs, username, ... }:
{
  # ---------- Nix ----------
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;

  nixpkgs.hostPlatform = "x86_64-linux";
  boot.kernelPackages = pkgs.linuxPackages_latest;

  environment.systemPackages = with pkgs; [
    git
    wget
    btop
    fastfetch
  ];

  # ---------- Network & trust ----------
  # One network stack on every Nix host: NetworkManager auto-DHCPs any NIC
  # with zero per-host config, and is required by the Plasma desktops anyway.
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  security.pki.certificateFiles = [ ../../caddy_root.crt ];

  # ---------- Time & locale ----------
  time.timeZone = "America/New_York";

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

  # ---------- Users & shell ----------
  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [ "wheel" "networkmanager" ];
    shell = pkgs.zsh;
  };

  programs.zsh.enable = true;
  environment.pathsToLink = [ "/share/zsh" ];

  # ---------- Store maintenance ----------
  # Automatic garbage collector and optimiser
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 10d";
  };

  nix.optimise.automatic = false;
  systemd.services.nix-gc.onSuccess = [ "nix-optimise.service" ];
}
