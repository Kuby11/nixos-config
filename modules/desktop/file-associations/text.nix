{ pkgs, ... }:
{
  home-manager.users.stender11.home.packages = [ pkgs.zed-editor ];

  xdg.mime.defaultApplications = {
    "text/markdown" = "dev.zed.Zed.desktop";
    "text/plain" = "dev.zed.Zed.desktop";
  };

  xdg.mime.addedAssociations."text/markdown" = "dev.zed.Zed.desktop";
}
