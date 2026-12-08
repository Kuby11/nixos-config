{ config, lib, pkgs, ... }:
let
  inherit (import ./settings.nix { inherit config lib pkgs; }) palettePath settingsPath;
  sessionTarget = config.programs.serpantinum.systemd.target;
in
{
  imports = [
    ./fonts
    ./apps/gtk
    ./apps/kitty.nix
    ./apps/qt
    ./apps/ski.nix
    ./apps/zed
  ];

  systemd.user.paths.serpantinum-app-opacity = {
    Unit = {
      Description = "Watch Serpantinum's palette and opacity for GTK, Qt, Kitty, and Ski";
      PartOf = [ sessionTarget ];
    };
    Path.PathChanged = [ palettePath settingsPath ];
    Install.WantedBy = [ sessionTarget ];
  };

  systemd.user.services.serpantinum-app-opacity = {
    Unit = {
      Description = "Sync GTK, Qt, Kitty, and Ski backgrounds with Serpantinum";
      After = [ "serpantinum-app-opacity.path" ];
      StartLimitIntervalSec = 0;
    };
    Service.Type = "oneshot";
    Install.WantedBy = [ sessionTarget ];
  };
}
