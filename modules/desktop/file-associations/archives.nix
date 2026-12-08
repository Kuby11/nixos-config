{ lib, pkgs, ... }:
{
  home-manager.users.stender11.home.packages = [ pkgs.file-roller ];

  xdg.mime.defaultApplications = lib.genAttrs [
    "application/vnd.rar"
    "application/x-7z-compressed"
    "application/x-bzip2-compressed-tar"
    "application/x-compressed-tar"
    "application/x-tar"
    "application/x-xz-compressed-tar"
    "application/x-zstd-compressed-tar"
    "application/zip"
  ] (_: "org.gnome.FileRoller.desktop");
}
