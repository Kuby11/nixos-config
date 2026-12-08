{ pkgs, ... }:
{
  home-manager.users.stender11.home.packages = [ pkgs.gnome-font-viewer ];

  xdg.mime.defaultApplications = {
    "font/otf" = "org.gnome.font-viewer.desktop";
    "font/ttf" = "org.gnome.font-viewer.desktop";
  };
}
