{ config, lib, pkgs, ... }:
let
  inherit (import ../settings.nix { inherit config lib pkgs; }) appCommand;
in
{
  systemd.user.services.serpantinum-app-opacity.Service.ExecStart = [
    (appCommand "ski" [ ] ''
      managed="$config_home/ski/managed.json"
      current='{}'
      if [[ -e $managed ]]; then
        current=$(jq -ec 'objects' -- "$managed")
      fi

      # Ski's background renderer supports 1–100% and watches this file for changes.
      opacity_percent=$((opacity_percent > 0 ? opacity_percent : 1))
      current=$(jq -c --argjson opacity "$opacity_percent" '.opacity = $opacity' <<< "$current")

      if [[ -n $background ]] && theme=$(jq -e --arg background "$background" '
        def color($role):
          .colors[$role].default.color as $value
          | if ($value | type) == "string" and ($value | test("^#[0-9a-fA-F]{6}$"))
            then $value else error("Invalid palette color: " + $role) end;
        {
          name: "Serpantinum",
          light: (.mode == "light"),
          base: $background,
          mantle: color("surface_container_low"),
          crust: color("surface"),
          surface0: $background,
          surface1: color("surface_container_high"),
          surface2: color("surface_container_highest"),
          text: color("on_surface"),
          subtext0: color("on_surface_variant"),
          subtext1: color("outline"),
          accent: color("primary"),
          green: color("secondary"),
          peach: color("tertiary"),
          red: color("error"),
          yellow: color("secondary_container")
        }
      ' -- "$palette" 2>/dev/null); then
        write_config "$state_home/ski/themes/serpantinum-shared.json" <<< "$theme"
        current=$(jq -c '.theme = "custom:serpantinum-shared"' <<< "$current")
      fi

      write_config "$managed" <<< "$current"
    '')
  ];
}
