{ lib, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/system/audio.nix
    ../../modules/system/boot.nix
    ../../modules/scripts/garbage-cleanup
    ../../modules/desktop/file-associations
    ../../modules/desktop/home-manager.nix
    ../../modules/desktop/sddm
    ../../modules/desktop/shell/serpantinum/nixos.nix
    ../../modules/services/docker.nix
    ../../modules/services/users.nix
    ../../modules/services/obs-studio.nix
    ../../modules/services/steam.nix
  ];

  nixpkgs.config.permittedInsecurePackages = [
    "electron-42.11.18"
  ];

  nix.extraOptions = ''
    !include /etc/nixos/github-token.conf
  '';

  programs.niri.enable = true;
  hardware.graphics.enable32Bit = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # The disks in hardware-configuration.nix belong to the VMware guest.
  home-manager.users.stender11.xdg.configFile."niri/config.kdl".text = lib.mkAfter ''
    output "Virtual-1" {
        mode "1920x1080@60"
        scale 1.0
    }
  '';

  # This VMware guest has failed to resume from automatic suspend.
  home-manager.users.stender11.programs.serpantinum.settings.idle.actions.suspend.enabled = false;

  networking.hostName = "main-laptop";
  networking.networkmanager.enable = true;

  time.timeZone = "Asia/Tbilisi";

  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "ka_GE.UTF-8";
    LC_IDENTIFICATION = "ka_GE.UTF-8";
    LC_MEASUREMENT = "ka_GE.UTF-8";
    LC_MONETARY = "ka_GE.UTF-8";
    LC_NAME = "ka_GE.UTF-8";
    LC_NUMERIC = "ka_GE.UTF-8";
    LC_PAPER = "ka_GE.UTF-8";
    LC_TELEPHONE = "ka_GE.UTF-8";
    LC_TIME = "ka_GE.UTF-8";
  };

  services.printing.enable = true;

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    fastfetch
    bibata-cursors
    dbus
    polkit
    shader-slang
  ];

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];

  system.stateVersion = "26.05";
}
