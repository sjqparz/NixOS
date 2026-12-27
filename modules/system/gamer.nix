{ pkgs, ... }:
{

#--------COMMANDS FOR STEAM--------#
#All GAMES: 
#  Proton-GE Latest
#  gamemoderun %command%

#HDR GAMES:
#  PROTON_ENABLE_WAYLAND=1 PROTON_ENABLE_HDR=1 WAYLANDDRV_PRIMARY_MONITOR=HDMI-A-2 gamemoderun %command%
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
    #Blocks xbox controller from connecting to hidraw, which fails to work with steam


    environment.systemPackages = with pkgs; [
        protonplus
        faugus-launcher
        vesktop
    ];
}
