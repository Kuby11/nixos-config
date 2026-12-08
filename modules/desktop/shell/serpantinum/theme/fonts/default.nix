{ config, lib, pkgs, ... }:
let
  inherit (import ../settings.nix { inherit config lib pkgs; }) appCommand;
  bundledFonts = "${config.programs.serpantinum.package}/share/serpantinum/assets/fonts";
in
{
  systemd.user.services.serpantinum-app-opacity.Service.ExecStart = lib.mkBefore [
    ("-" + appCommand "fonts" [ pkgs.fontconfig pkgs.python3 ] ''
      python3 ${./sync-fonts.py} "$settings" "$config_home" \
        ${lib.escapeShellArg config.xdg.dataHome} ${lib.escapeShellArg bundledFonts}
    '')
  ];
}
