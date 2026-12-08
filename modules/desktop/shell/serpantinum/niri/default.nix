{ config, lib, pkgs, ... }:
let
  inherit (import ../theme/settings.nix { inherit config lib pkgs; })
    palettePath
    settingsPath
    defaultOpacity
    readOpacity
    writeConfig
    ;
  colorsPath = "${config.xdg.stateHome}/niri/serpantinum-colors.kdl";
  opacityPath = "${config.xdg.stateHome}/niri/serpantinum-opacity.kdl";
  sessionTarget = config.programs.serpantinum.systemd.target;

  blurRules = import ../../../niri/blur-rules.nix { inherit lib; };
  opacityOverride = config.programs.niri.blurOpacity;
  initialOpacity = builtins.toJSON (lib.defaultTo defaultOpacity opacityOverride / 100.0);

  syncTheme = pkgs.writeShellScript "sync-niri-serpantinum-theme" ''
    set -euo pipefail
    export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.diffutils pkgs.jq ]}
    palette=$1
    settings=$2
    colors_output=$3
    opacity_output=$4

    ${writeConfig}

    if primary=$(jq -er '.colors.primary.default.color | strings | select(test("^#[0-9a-fA-F]{6}$"))' -- "$palette" 2>/dev/null); then
      outline="$primary"66
      write_config "$colors_output" <<EOF
    layout {
        focus-ring {
            active-color "$outline"
        }
        border {
            active-color "$outline"
        }
    }
    EOF
    fi

    ${readOpacity}
    write_config "$opacity_output" <<EOF
    ${blurRules { opacity = "$opacity"; launcher = true; }}EOF
  '';
in
{
  xdg.configFile."niri/config.kdl".text = lib.mkAfter ''
    window-rule {
        background-effect {
            blur true
        }
    }

    ${blurRules { opacity = initialOpacity; launcher = true; }}
    include optional=true ${builtins.toJSON colorsPath}
    ${lib.optionalString (opacityOverride == null) ''
      include optional=true ${builtins.toJSON opacityPath}
    ''}
  '';

  systemd.user.paths.serpantinum-niri-colors = {
    Unit = {
      Description = "Watch Serpantinum's palette and opacity for Niri";
      PartOf = [ sessionTarget ];
    };
    Path.PathChanged = [ palettePath settingsPath ];
    Install.WantedBy = [ sessionTarget ];
  };

  systemd.user.services.serpantinum-niri-colors = {
    Unit = {
      Description = "Sync Niri's active outline and blur opacity with Serpantinum";
      After = [ "serpantinum-niri-colors.path" ];
      # Moving the opacity slider can trigger several syncs per second.
      StartLimitIntervalSec = 0;
    };
    Service = {
      Type = "oneshot";
      ExecStart = ''${syncTheme} "${palettePath}" "${settingsPath}" "${colorsPath}" "${opacityPath}"'';
    };
    Install.WantedBy = [ sessionTarget ];
  };
}
