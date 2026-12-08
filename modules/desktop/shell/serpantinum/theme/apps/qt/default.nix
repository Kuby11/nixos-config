{ config, lib, pkgs, ... }:
let
  inherit (import ../../settings.nix { inherit config lib pkgs; }) appCommand;
  kvantum = pkgs.qt6Packages.qtstyleplugin-kvantum;
in
{
  qt = {
    enable = true;
    # Both Qt 5 and Qt 6 recognize this platform theme.
    platformTheme.name = "qtct";
    style.package = [
      kvantum
      # Both plugins ship the same built-in themes.
      (lib.lowPrio pkgs.libsForQt5.qtstyleplugin-kvantum)
    ];
  };

  xdg.configFile."Kvantum/kvantum.kvconfig".text = ''
    [General]
    theme=Serpantinum
  '';

  systemd.user.services.serpantinum-app-opacity.Service.ExecStart = [
    (appCommand "qt" [ pkgs.python3 ] ''
      [[ -n $background ]] || exit 0
      radius=$(jq -er '.theme.borderRadius | numbers | [., 0] | max | [., 24] | min | floor' \
        -- "$settings" 2>/dev/null) || radius=16
      python3 ${./sync-theme.py} "$palette" "$config_home" "$opacity" "$radius" ${kvantum}/share/Kvantum
    '')
  ];
}
