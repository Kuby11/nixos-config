{ config, inputs, lib, ... }:
{
  imports = [ inputs.serpantinum.nixosModules.default ];

  programs.serpantinum.enable = lib.any (
    home: home.programs.serpantinum.enable or false
  ) (lib.attrValues config.home-manager.users);

  programs.ski = {
    enable = true;
    defaultFileManager = true;
  };

  # Niri's portal preferences take precedence over the common configuration.
  xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser" = "ski";
}
