{ pkgs, ... }:
{
  home-manager.users.stender11.home.packages = [ pkgs.gnome-disk-utility ];

  # GVfs enables UDisks2 and exposes the attached volumes to the file manager.
  services.gvfs.enable = true;

  xdg.mime.defaultApplications."application/vnd.efi.iso" = "gnome-disk-image-mounter.desktop";
}
