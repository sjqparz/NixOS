{ pkgs, inputs, username, ... }:
{

  programs.dux-calendar = {
      enable = true;
      systemd.enable = true;
    };

  programs.dux-files = {
      enable = true;
      systemd.enable = true;
  };
  xdg.portal.config.common."org.freedesktop.impl.portal.FileChooser" = [ "dfiles" ];

  home-manager.users.${username} = {
    imports = [ 
      inputs.dms.homeModules.dank-material-shell
      inputs.dms-plugin-registry.homeModules.default
    ];

    programs.dank-material-shell = {
      enable = true;
      enableSystemMonitoring = true;
      enableDynamicTheming = true;
      enableAudioWavelength = true;

      plugins = {
        wallpaperCarousel.enable = true;
        dmsThemeSync.enable = true;
        quickCapture.enable = true;
        calculator.enable = true;
        amdGpuMonitor.enable = true;
      };
    };

    wayland.windowManager.hyprland.extraConfig = ''
      local ipc = "dms ipc call "

      hl.on("hyprland.start", function()
        hl.exec_cmd("dms run")
      end)

      hl.bind(mainMod .. " + SPACE",     hl.dsp.exec_cmd("dms ipc call spotlight toggle"))
      hl.bind(mainMod .. " + Z",         hl.dsp.exec_cmd("dms ipc call control-center toggle"))
      hl.bind(mainMod .. " + P",         hl.dsp.exec_cmd("dms ipc wallpaperCarousel toggle"))
    '';

  };

}