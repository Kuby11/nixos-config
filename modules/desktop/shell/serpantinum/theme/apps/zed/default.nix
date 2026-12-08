{ config, lib, pkgs, ... }:
let
  inherit (import ../../settings.nix { inherit config lib pkgs; }) palettePath settingsPath backgroundRole readOpacity;
  zedThemePath = "${config.xdg.configHome}/zed/themes/serpantinum.json";
  sessionTarget = config.programs.serpantinum.systemd.target;
  syncZedTheme = pkgs.writeShellScript "sync-serpantinum-zed-theme" ''
    set -euo pipefail
    export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.diffutils pkgs.jq ]}
    palette=$1
    settings=$2
    output=$3
    ${readOpacity}
    printf -v alpha '%02x' "$(( (opacity_percent * 255 + 50) / 100 ))"

    # Zed paints the active line over the base. Add 20 percentage points after compositing.
    remaining=$((100 - opacity_percent))
    line_alpha=ff
    if (( remaining > 20 )); then
      printf -v line_alpha '%02x' "$(( (20 * 255 + remaining / 2) / remaining ))"
    fi

    mkdir -p -- "$(dirname -- "$output")"
    pending=$(mktemp "$output.XXXXXX")
    trap 'rm -f -- "$pending"' EXIT

    jq -e \
      --arg alpha "$alpha" \
      --arg line_alpha "$line_alpha" \
      --arg background_role ${lib.escapeShellArg backgroundRole} \
      -f ${./theme.jq} "$palette" > "$pending"

    if ! cmp -s -- "$pending" "$output"; then
      mv -fT -- "$pending" "$output"
    fi
  '';
in
{
  # Zed's client decorations paint a black shadow underneath translucent windows.
  home.sessionVariables.ZED_WINDOW_DECORATIONS = "server";
  systemd.user.sessionVariables.ZED_WINDOW_DECORATIONS = "server";

  systemd.user.paths.serpantinum-zed-theme = {
    Unit = {
      Description = "Watch Serpantinum's palette and opacity for Zed";
      PartOf = [ sessionTarget ];
    };
    Path.PathChanged = [ palettePath settingsPath ];
    Install.WantedBy = [ sessionTarget ];
  };

  systemd.user.services.serpantinum-zed-theme = {
    Unit = {
      Description = "Apply the Serpantinum palette and opacity to Zed";
      StartLimitIntervalSec = 0;
      ConditionPathExists = palettePath;
      PartOf = [ sessionTarget ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = ''${syncZedTheme} "${palettePath}" "${settingsPath}" "${zedThemePath}"'';
    };
    Install.WantedBy = [ sessionTarget ];
  };
}
