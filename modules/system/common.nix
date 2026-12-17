# Settings shared by every host, desktop or server.
# Don't import this directly into hosts/<name> — import desktop.nix or
# server.nix instead; each one pulls this in and adds its own baseline.
{ pkgs, username, ... }:
{
  # ---------- Nix ----------
  # Turn on the modern `nix` subcommands and the flake syntax —
  # this is what makes `nixos-rebuild switch --flake .#host` work at all.
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Allow packages with restrictive licenses (spotify, vivaldi, brave, ...).
  nixpkgs.config.allowUnfree = true;

  # All our machines are plain x86_64; declaring the platform lets Nix
  # catch packages that can't build for it before it starts building.
  nixpkgs.hostPlatform = "x86_64-linux";

  # Newest stable kernel series from nixpkgs instead of the branch default.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Minimal toolkit every machine gets, headless or graphical.
  environment.systemPackages = with pkgs; [
    git
    wget
    btop
    fastfetch
  ];

  # ---------- Network & trust ----------
  # One network stack on every Nix host: NetworkManager auto-DHCPs any NIC
  # with zero per-host config, and the Plasma desktops require it anyway.
  networking.networkmanager.enable = true;

  # Default-deny firewall; enabled services (ssh, tailscale, ...) open the
  # ports they need themselves.
  networking.firewall.enable = true;

  # Trust our own Caddy root CA system-wide, so https to forge.home.net and
  # friends verifies on every host without per-machine fiddling.
  # (path is relative to this file: repo root /caddy_root.crt)
  security.pki.certificateFiles = [ ../../caddy_root.crt ];

  # ---------- Time & locale ----------
  time.timeZone = "America/New_York";

  # US English as the default, and extraLocaleSettings pins each LC_*
  # category (paper size, time format, phone/number formats, ...) to it
  # explicitly so nothing falls back to odd defaults.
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
  # My account on every host.
  users.users.${username} = {
    isNormalUser = true;    # regular human account (not a service account)
    description = username; # GECOS comment field in /etc/passwd
    # wheel      = allowed to use sudo
    # networkmanager = allowed to control Wi-Fi/connections without root
    extraGroups = [ "wheel" "networkmanager" ];
    shell = pkgs.zsh;
  };

  # Registers zsh in /etc/shells — required before it can be a login shell.
  programs.zsh.enable = true;

  # Merge the /share/zsh directory of every package into one tree — this is
  # what makes tab-completions for installed programs actually exist.
  environment.pathsToLink = [ "/share/zsh" ];

  # ---------- Store maintenance ----------
  # Weekly garbage collection: delete store paths nothing references for
  # 10 days (old system generations, build leftovers).
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 10d";
  };

  # Store optimisation (hardlinking duplicate files to save disk) runs
  # right after each GC instead of on its own separate schedule.
  nix.optimise.automatic = false;
  systemd.services.nix-gc.onSuccess = [ "nix-optimise.service" ];
}
