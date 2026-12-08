{ config, lib, pkgs, ... }:
let
  inherit (import ../../settings.nix { inherit config lib pkgs; }) appCommand;
in
{
  systemd.user.services.serpantinum-app-opacity.Service.ExecStart = [
    (appCommand "gtk" [ pkgs.gawk pkgs.glib.bin pkgs.gnugrep ] ''
      # The palette holds the effective mode even when a preset overrides the setting.
      mode=$(jq -er '.mode | select(. == "dark" or . == "light")' -- "$palette" 2>/dev/null) ||
        mode=$(jq -er '.theme.mode | select(. == "dark" or . == "light")' -- "$settings" 2>/dev/null) || mode=
      gtk_dark=
      case $mode in
        dark) gtk_dark=true; scheme=prefer-dark ;;
        light) gtk_dark=false; scheme=default ;;
      esac

      if [[ -n $gtk_dark ]]; then
        gsettings_cmd=(gsettings --schemadir ${pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas})
        interface=org.gnome.desktop.interface
        if current=$("''${gsettings_cmd[@]}" get "$interface" color-scheme) && [[ $current != "'$scheme'" ]]; then
          "''${gsettings_cmd[@]}" set "$interface" color-scheme "$scheme" || true
        fi
      fi

      for gtk in gtk-3.0 gtk-4.0; do
        directory="$config_home/$gtk"
        fallback=@window_bg_color
        if [[ $gtk == gtk-3.0 ]]; then
          fallback=@theme_bg_color
        fi
        color=''${background:-$fallback}

        write_config "$directory/serpantinum-opacity.css" <<CSS
      window.background:not(.fullscreen),
      window.media-viewer:not(.fullscreen) {
        background-color: alpha($color, $opacity);
      }
      CSS
        include='@import url("serpantinum-opacity.css");'
        if ! grep -Fxq -- "$include" "$directory/gtk.css" 2>/dev/null; then
          printf '\n%s\n' "$include" >> "$directory/gtk.css"
        fi

        if [[ -n $gtk_dark ]]; then
          gtk_settings="$directory/settings.ini"
          key=gtk-application-prefer-dark-theme
          value=$gtk_dark
          if [[ $gtk == gtk-4.0 ]]; then
            key=gtk-interface-color-scheme
            value=$mode
          fi
          input=/dev/null
          if [[ -f $gtk_settings ]]; then
            input=$gtk_settings
          fi
          awk -v key="$key" -v value="$value" -f ${./settings.awk} "$input" \
            | write_config "$gtk_settings"
        fi
      done
    '')
  ];
}
