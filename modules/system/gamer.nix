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

    # xpadneo binds Xbox controllers over Bluetooth and masks them as Xbox 360
    # pads so the kernel evdev path (js/event devices) carries input. Steam's
    # bundled SDL also finds the controller's raw hidraw node and drives it
    # directly with the *USB* 360 protocol, which a Bluetooth controller never
    # answers -- Steam then shows the pad as connected but reads no events.
    # Deny the hidraw node of every xpadneo-bound device so only the evdev
    # path exists. This is the permanent form of the manual
    # `chmod 000 /dev/hidrawN` workaround.
    # Matches on driver (xpadneo) so nothing else is affected; js*/event*
    # nodes, battery sysfs and rumble via evdev remain untouched.
    services.udev.extraRules = ''
      ACTION!="remove", DRIVERS=="xpadneo", SUBSYSTEM=="hidraw", MODE:="0000", TAG-="uaccess"
    '';

    environment.systemPackages = with pkgs; [
        protonplus
        faugus-launcher
        vesktop
    ];
}
