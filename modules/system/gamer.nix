{ pkgs, ... }:
{

#--------COMMANDS FOR STEAM--------#
#All GAMES:
#  gamemoderun %command%
#  gamescope -W 3840 -H 2160 -f 

#HDR GAMES:
#  PROTON_ENABLE_WAYLAND=1 PROTON_ENABLE_HDR=1
#----------------------------------#
    
    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
      gamescopeSession = {
        enable = true;
        env = {
          WLR_RENDERER = "vulkan";
          DXVK_HDR = "1";
        };
        args = [
         "--adaptive-sync"
         "--hdr-enabled"
        ];
      };
    };

    programs.gamescope = {
      enable     = true;
      #enableWsi  = true;
    };

    programs.gamemode.enable = true;
    
    #Xbox controller support
    hardware.xpadneo.enable = true;

    # Oculus Rift S (lbgos/rift-s-linux Monado fork as SteamVR driver).
    # Seat access for the HMD USB + camera hidraw nodes, and keep the HMD
    # camera (2833:4051) USB autosuspend off - the known Rift S dropout cause.
    # Matches upstream packaging/aur/rift-s-linux-git/70-monado-rifts.rules.
    services.udev.extraRules = ''
      SUBSYSTEM=="usb", ATTRS{idVendor}=="2833", TAG+="uaccess"
      KERNEL=="hidraw*", ATTRS{idVendor}=="2833", TAG+="uaccess"
      ACTION=="add|bind", SUBSYSTEM=="usb", ATTR{idVendor}=="2833", ATTR{idProduct}=="4051", TEST=="power/control", ATTR{power/control}="on"
    '';

    environment.systemPackages = with pkgs; [
        protonplus
        faugus-launcher
        vesktop
    ];
}
