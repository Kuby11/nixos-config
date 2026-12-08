{ config, lib, pkgs, ... }:
let
  inherit (import ../settings.nix { inherit config lib pkgs; }) appCommand;
in
{
  # Kitty renders the background for Fish and other shells running in it.
  programs.kitty.extraConfig = ''
    include themes/serpantinum.conf
    include themes/serpantinum-opacity.conf
  '';

  systemd.user.services.serpantinum-app-opacity.Service.ExecStart = [
    (appCommand "kitty" [ pkgs.procps ] ''
      kitty_opacity="$config_home/kitty/themes/serpantinum-opacity.conf"
      kitty_config="background_opacity $opacity"
      if [[ -n $background ]]; then
        kitty_config+=$'\n'"background $background"
      fi

      if ! cmp -s -- "$kitty_opacity" <<< "$kitty_config"; then
        write_config "$kitty_opacity" <<< "$kitty_config"
        if [[ -f "$config_home/kitty/kitty.conf" ]]; then
          pkill -USR1 -u "$(id -u)" -x '(kitty|[.]kitty-wrapped)' || true
        fi
      fi
    '')
  ];
}
