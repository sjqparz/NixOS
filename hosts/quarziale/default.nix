{ config, pkgs, username, inputs, ... }:

{
  imports =
    [
      ./hardware.nix
      ../../modules/system/desktop.nix
      ../../modules/system/home-manager.nix
      ../../modules/system/sddm.nix
      ../../modules/home/hyprland.nix
      ../../modules/home/dms.nix
      ../../modules/system/gamer.nix
    ];

  environment.systemPackages = with pkgs; [
    alsa-utils
    cifs-utils
    vulkan-tools
    qimgv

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

  # ---------- Boot: systemd-boot (replaces themed GRUB) ----------
  # Quarziale is UEFI, the ESP is the vfat mounted at /boot (hardware.nix:
  # BA64-7543), root is plain ext4 - no LUKS, no ZFS, no mdraid. The easy case.
  #
  # This is step 1 of "Cachy kernel + Secure Boot". Step 2 is the CachyOS-signed
  # EAC chain, which requires systemd-boot and nothing else; nixpkgs itself signs
  # no boot artifacts (boot/loader/systemd-boot/systemd-boot.nix has zero signing
  # hooks at this rev), so all signing comes from the CachyOS side. Nothing is
  # signed yet - leave Secure Boot disabled in the BIOS until step 2 is enrolled.
  boot.loader = {
    # Enabling systemd-boot already sets grub.enable to a weak (mkDefault) false
    # inside nixpkgs; written long-hand so the intent survives module changes.
    grub.enable = false;
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
    efi.efiSysMountPoint = "/boot";

    # timeout = null (the default) writes "timeout menu-force" to loader.conf, so
    # every boot stalls for a keypress. 5 s keeps the auto-boot the GRUB theme had.
    timeout = 5;

    systemd-boot = {
      # No themes: systemd-boot draws plain text on the firmware console, which is
      # why sleek-grub-theme left systemPackages.
      # "auto" = pick by heuristics, "max" = highest mode the firmware offers and
      # that can come up blank if the panel will not sync it. Pressing r in the
      # menu cycles modes and SAVES the choice in an EFI variable that then
      # overrides this line (Shift+r forgets it).
      consoleMode = "auto";

      # Every generation copies a kernel and an initrd onto the ESP and
      # linuxPackages_latest rebuilds often, so generations are capped. Raise it
      # once `df -h /boot` proves the ESP has room.
      configurationLimit = 4;

      # Pressing "e" edits the kernel command line, which is an unauthenticated
      # root shell (append init=/bin/sh). Harmless with Secure Boot off; with it
      # on it defeats the point, so it goes.
      editor = false;

      # Windows lives on its own disk and its own ESP - the old GRUB stanza
      # chainloaded /EFI/Microsoft/Boot/bootmgfw.efi from FAT volume D04E-B4B1,
      # while the NixOS ESP is BA64-7543. systemd-boot's own "auto-windows"
      # detection only covers Windows and NixOS sharing one ESP, so this host has
      # to be checked rather than assumed. After the first systemd-boot boot:
      #   bootctl list | grep -iB1 -A3 windows
      # If nothing appears, the fix is a `windows` entry whose value is a UEFI
      # device handle, readable only from the firmware:
      #   1. enable edk2-uefi-shell.enable below; nixos-rebuild boot; reboot
      #   2. pick "EDK2 UEFI Shell" in the menu
      #   3. map -c                                   -> FS0:, FS1:, ...
      #   4. ls FS0:\EFI                               -> repeat until one shows
      #      a "Microsoft" directory
      #   5. FS0:\EFI\Microsoft\Boot\Bootmgfw.efi      -> proves the handle
      #   6. set windows."11".efiDeviceHandle = "FS0" below, drop the shell entry
      # WARNING: that entry boots Windows through the EDK2 shell, and the shell is
      # unsigned - Secure Boot will refuse it. With Secure Boot on, reach Windows
      # from the firmware's own boot menu instead until the shell is signed.
      # boot.loader.systemd-boot.edk2-uefi-shell.enable = true;
      # boot.loader.systemd-boot.windows."11".efiDeviceHandle = "FS0";
    };
  };

  # The CachyOS kernel and the signed EAC bootloader come from lantian's Hydra,
  # not cache.nixos.org. Declaring the cache now, one rebuild BEFORE the kernel
  # switch, matters: nix reads substituters from the config the system is
  # *running*, so enabling it in the same rebuild that switches kernels means
  # building those packages locally instead of downloading them.
  nix.settings.substituters = [ "https://cache.lantian.pub/lantian" ];
  nix.settings.trusted-public-keys = [
    "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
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

  networking.hostName = "quarziale";

  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    wooting.enable = true;
    alsa.enablePersistence = true;
  };

  services = { 
    printing.enable = true;
    displayManager.defaultSession = "hyprland";
    xserver.displayManager.setupCommands = ''
    ${pkgs.xrandr}/bin/xrandr --output HDMI-A-1 --off --output HDMI-A-2 --auto --primary
  '';
  };

  home-manager.users.${username} = { 
    wayland.windowManager.hyprland.extraConfig = builtins.readFile ./monitor.lua;
    home.sessionVariables.SDL_JOYSTICK_HIDAPI_XBOX = "0";
  };
  
time.hardwareClockInLocalTime = true;

system.stateVersion = "26.11"; 

}
