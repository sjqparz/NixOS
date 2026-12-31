{ config, pkgs, username, ... }:

{
  imports =
    [
      ./hardware.nix
      ../../modules/system/desktop.nix   # base: common + desktop stack
      ../../modules/system/home-manager.nix
      ../../modules/system/sddm.nix
      ../../modules/home/plasma.nix
      #../../modules/home/hyprland.nix
      #../../modules/home/serpantinum.nix
      ../../modules/system/tailscale.nix
    ];

  environment.systemPackages = with pkgs; [
    alsa-utils
    cifs-utils

    obsidian
    
    sirikali
    gocryptfs

    proton-vpn
    zoom-us
  ];

  boot.loader = { 
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  fileSystems."/mnt/truenas/obsidian" = {
    device = "//42.0.69.27/obsidian";
    fsType = "cifs";
    options = [
      "credentials=/home/sean/.smb/truenas-smb-creds"
      "uid=1000"
      "gid=1000"                       
      "x-systemd.automount"
      "noauto"
      "_netdev"
      "x-systemd.device-timeout=5s"
      "x-systemd.mount-timeout=5s"
    ];
  };

  networking = {
    hostName = "framework";
    wireless.enable = true;
  };

  hardware.alsa.enablePersistence = true;
  
  services = {
    fwupd.enable = true;
    fprintd.enable = true;
    printing.enable = true;
    libinput.enable = true;
    displayManager.defaultSession = "plasma";
    pipewire.wireplumber.extraConfig."10-bluez" = {
      "monitor.bluez.properties" = {
        "bluez5.roles" = [ "a2dp_source" "bap_sink" "bap_source" "hfp_hf" "hfp_ag" ];
      };
    };
  };

  home-manager.users.${username}.wayland.windowManager.hyprland.extraConfig =
    builtins.readFile ./monitor.lua;

time.hardwareClockInLocalTime = true;

system.stateVersion = "26.11"; 

}
