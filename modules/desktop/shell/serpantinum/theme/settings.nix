{ config, lib, pkgs }:
let
  # The Serpantinum launcher sets QS_STATE_DIR under ~/.local/state.
  palettePath = "${config.home.homeDirectory}/.local/state/serpantinum/matugen/palette.json";
  settingsPath = "${config.xdg.configHome}/serpantinum/settings.json";
  defaultOpacity = lib.defaultTo 100 (config.programs.serpantinum.settings.theme.elementOpacity or null);
  # Match Serpantinum's built-in Kitty template.
  backgroundRole = "surface_container";

  # Generators pass in their settings path, including when the shell has yet to create it.
  readOpacity = ''
    opacity_percent=$(jq -er '.theme.elementOpacity | numbers | select(. >= 0 and . <= 100 and . == floor)' -- "$settings" 2>/dev/null) ||
      opacity_percent=${toString defaultOpacity}
    printf -v opacity '%d.%02d' "$((opacity_percent / 100))" "$((opacity_percent % 100))"
  '';

  writeConfig = ''
    write_config() (
      output=$1
      mkdir -p -- "$(dirname -- "$output")"
      pending=$(mktemp "$output.XXXXXX")
      trap 'rm -f -- "$pending"' EXIT
      cat > "$pending"
      if ! cmp -s -- "$pending" "$output"; then
        mv -fT -- "$pending" "$output"
      fi
    )
  '';
in
{
  inherit
    palettePath
    settingsPath
    defaultOpacity
    backgroundRole
    readOpacity
    writeConfig
    ;

  appCommand = name: extraPackages: body:
    let
      sync = pkgs.writeShellScript "sync-serpantinum-${name}-theme" ''
        set -euo pipefail
        export PATH=${lib.makeBinPath ([ pkgs.coreutils pkgs.diffutils pkgs.jq ] ++ extraPackages)}
        palette=$1
        settings=$2
        config_home=$3
        state_home=$4
        ${readOpacity}
        ${writeConfig}

        background=$(jq -er '.colors["${backgroundRole}"].default.color | strings | select(test("^#[0-9a-fA-F]{6}$"))' -- "$palette" 2>/dev/null) || background=
        ${body}
      '';
    in
    ''${sync} "${palettePath}" "${settingsPath}" "${config.xdg.configHome}" "${config.xdg.stateHome}"'';
}
