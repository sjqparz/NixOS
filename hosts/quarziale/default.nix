{ config, pkgs, username, inputs, ... }:

{
  imports =
    [
      ./hardware.nix
      ../../modules/system/desktop.nix   # base: common + desktop stack
      ../../modules/system/home-manager.nix
      ../../modules/system/sddm.nix
      ../../modules/home/hyprland.nix
      ../../modules/home/dms.nix
      ../../modules/system/gamer.nix
    ];

  # Steam/xpadneo collision over the Xbox Elite pad's raw HID node.
  # xpadneo claims the pad over Bluetooth; its evdev path (js*/event*)
  # carries input fine, but Steam's SDL also opens the pad's raw hidraw
  # node and speaks the wired Xbox 360 protocol to a Bluetooth pad, which
  # never answers: Steam shows the pad connected and reads no inputs.
  # Denying that hidraw node forces Steam onto evdev. This is the permanent
  # form of the manual `sudo chmod 000 /dev/hidrawN`.
  #
  # Placement matters: udev reads rule files in lexicographic order, and
  # Steam's 99-steam-controller-perms.rules re-tags every hidraw node with
  # uaccess (an ACL for the seat user), so rules sorting before it lose.
  # services.udev.extraRules lands in 99-local.rules and therefore cannot
  # win; this file sorts last, installed via services.udev.packages.
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "zz-hidraw-deny-xpadneo";
      destination = "/etc/udev/rules.d/zz-hidraw-deny-xpadneo.rules";
      text = ''
        ACTION!="remove", DRIVERS=="xpadneo", SUBSYSTEM=="hidraw", MODE:="0000", TAG-="uaccess"
      '';
    })
  ];

  environment.systemPackages = with pkgs; [
    alsa-utils
    cifs-utils
    vulkan-tools
    qimgv

    sleek-grub-theme
    obsidian
    
    #nemo-with-extensions
    file-roller
    
    davinci-resolve
    zoom-us
    proton-vpn
    orca-slicer
    
    impression

    chromium
  ];

  fileSystems."/mnt/truenas/dump" = {
    device = "//42.0.69.27/dump";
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

  boot.loader.systemd-boot.enable = false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    device = "nodev";
    theme = pkgs.sleek-grub-theme.override {
      withStyle = "dark";
    };
    extraEntries = ''
      menuentry "Windows" {
        insmod part_gpt
        insmod fat
        insmod search_fs_uuid
        insmod chain
        search --fs-uuid --set=root D04E-B4B1
        chainloader /EFI/Microsoft/Boot/bootmgfw.efi
      }
    '';
  };

  time.hardwareClockInLocalTime = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  hardware.wooting.enable = true;
  
  networking.hostName = "quarziale";

  services.printing.enable = true;

  hardware.alsa.enablePersistence = true;

  home-manager.users.${username}.wayland.windowManager.hyprland.extraConfig =
    builtins.readFile ./monitor.lua;

  services.displayManager.defaultSession = "hyprland";
  services.xserver.displayManager.setupCommands = ''
    ${pkgs.xrandr}/bin/xrandr --output HDMI-A-1 --off --output HDMI-A-2 --auto --primary
  ''; 
  
system.stateVersion = "26.11"; 

}
