{ config, inputs, lib, pkgs, ... }:
let
  blurRules = import ./blur-rules.nix { inherit lib; };
  opacity = lib.defaultTo 65 config.programs.niri.blurOpacity;
  overridesPath = "${config.xdg.configHome}/niri/opacity-overrides.kdl";
  overridesTemplate = pkgs.writeText "niri-opacity-overrides.kdl" ''
    // Save to apply changes immediately. Run `niri msg pick-window` to find an app ID or title.
    // Add title="^Writing$" to the same match line to match only a window with that title.
    // window-rule {
    //     match app-id="^kitty$"
    //     opacity 0.90
    // }
  '';
in
{
  imports = [
    inputs.niri.homeModules.niri
  ];

  options.programs.niri.blurOpacity = lib.mkOption {
    type = lib.types.nullOr (lib.types.ints.between 0 100);
    default = null;
    example = 65;
    description = ''
      Shared opacity percentage for blurred Niri windows and layers. Null
      follows Serpantinum's Element opacity, or uses 65 without Serpantinum.
    '';
  };

  config.xdg.configFile."niri/config.kdl" = {
    text = lib.mkMerge [
      (builtins.readFile ./config.kdl + lib.optionalString (!(config.programs.serpantinum.enable or false)) (
        blurRules { opacity = builtins.toJSON (opacity / 100.0); }
      ))
      ''
        include "${./animations/glide.kdl}"
      ''
      # Apply repository overrides after the shell's rules and local overrides last.
      (lib.mkOrder 1900 ''
        include "${./opacity-overrides.kdl}"
        include optional=true ${builtins.toJSON overridesPath}
      '')
    ];
    force = true;
  };

  config.home.activation.seedNiriOpacityOverrides = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e ${lib.escapeShellArg overridesPath} ] && [ ! -L ${lib.escapeShellArg overridesPath} ]; then
      run ${pkgs.coreutils}/bin/mkdir -p ${lib.escapeShellArg (builtins.dirOf overridesPath)}
      run ${pkgs.coreutils}/bin/cp --update=none --no-preserve=mode ${overridesTemplate} ${lib.escapeShellArg overridesPath}
    fi
  '';
}
