{ pkgs, ... }:
{
  home-manager.users.stender11.home.packages = [ pkgs.papers ];

  xdg.mime.defaultApplications."application/pdf" = "org.gnome.Papers.desktop";
}
