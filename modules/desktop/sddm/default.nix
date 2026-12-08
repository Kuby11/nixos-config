{ config, lib, pkgs, ... }:
let
  themeOwner = "stender11";
  home = config.home-manager.users.${themeOwner};
  inherit (import ../shell/serpantinum/theme/settings.nix {
    config = home;
    inherit lib pkgs;
  }) palettePath settingsPath;
  serpantinum = home.programs.serpantinum.package;
  assets = "${serpantinum}/share/serpantinum";
  stateDir = "/var/lib/serpantinum-sddm";
  wallpaperCache = "${home.home.homeDirectory}/.cache/serpantinum/wallpaper";

  theme = pkgs.runCommand "serpantinum-sddm-material-you"
    {
      src = "${assets}/config/sddm/themes/material-you";
    }
    ''
      theme="$out/share/sddm/themes/material-you"
      mkdir -p "$theme"
      cp -R "$src/." "$theme"
      chmod u+w "$theme"
      rm "$theme/Main.qml"
      substitute ${./material-you/Main.qml} "$theme/Main.qml" --replace-fail '@stateDir@' '${stateDir}'
    '';
in
{
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    theme = "material-you";
  };

  environment.systemPackages = [ theme ];

  # The desktop user publishes appearance assets. SDDM can read them as its own user.
  systemd.tmpfiles.rules = [ "d ${stateDir} 2750 ${themeOwner} sddm -" ];
  systemd.paths.serpantinum-sddm-look = {
    description = "Watch Serpantinum's lock screen appearance";
    wantedBy = [ "multi-user.target" ];
    pathConfig.PathChanged = [
      settingsPath
      palettePath
      wallpaperCache
    ];
  };
  systemd.services.serpantinum-sddm-look = {
    description = "Sync Serpantinum's lock screen appearance to SDDM";
    wantedBy = [ "display-manager.service" ];
    before = [ "display-manager.service" ];
    after = [ "systemd-tmpfiles-setup.service" ];
    unitConfig.StartLimitIntervalSec = 0;
    path = [
      pkgs.ffmpeg
      pkgs.fontconfig
    ];
    environment = {
      XDG_CONFIG_HOME = home.xdg.configHome;
      XDG_DATA_HOME = home.xdg.dataHome;
    };
    serviceConfig = {
      Type = "oneshot";
      User = themeOwner;
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ReadWritePaths = [ stateDir ];
      ExecStart = lib.escapeShellArgs [
        "${pkgs.python3}/bin/python3"
        "${./sync-look.py}"
        settingsPath
        palettePath
        wallpaperCache
        "${assets}/assets/fonts"
        stateDir
      ];
    };
  };
}
