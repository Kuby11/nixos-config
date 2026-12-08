{ config, inputs, lib, pkgs, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) system;
  upstreamPackage = inputs.serpantinum.packages.${system}.default;
  shellConfig = pkgs.replaceVars ./niri/niri.kdl {
    serpantinum = lib.getExe config.programs.serpantinum.package;
  };
  inherit (import ./theme/settings.nix { inherit config lib pkgs; }) settingsPath writeConfig;
in
{
  imports = [
    inputs.serpantinum.homeManagerModules.default
    ./niri
    ./theme
  ];

  home.packages = [ pkgs.fira-code ];
  fonts.fontconfig.enable = true;

  programs.serpantinum = {
    enable = true;
    package = upstreamPackage.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        install -m644 ${./launcher/Launcher.qml} "$out/share/serpantinum/quickshell/launcher/Launcher.qml"
      '';
    });
    systemd.enable = true;
    # Bar attachment overrides the OSD's screen position on solid and fill bars.
    settings.osd.attachToBar = false;
  };

  # Upstream only seeds settings.json when it is missing.
  home.activation.serpantinumIdleSuspend =
    lib.mkIf (config.programs.serpantinum.settings.idle.actions.suspend.enabled == false)
      (lib.hm.dag.entryAfter [ "serpantinumSettings" ] ''
        (
          settings=${lib.escapeShellArg settingsPath}
          jq=${lib.getExe pkgs.jq}
          if [[ -f $settings ]] && ! "$jq" -e '.idle.actions.suspend.enabled == false' "$settings" >/dev/null; then
            ${writeConfig}
            settings=$(readlink -f -- "$settings")
            updated=$("$jq" -e '.idle.actions.suspend.enabled = false' "$settings")
            run write_config "$settings" <<< "$updated"
          fi
        )
      '');

  xdg.configFile."niri/config.kdl".text = lib.mkAfter ''
    include "${shellConfig}"
  '';
}
