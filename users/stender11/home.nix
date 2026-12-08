{ config, pkgs, inputs, ... }:
{
  imports = [
    ../../modules/desktop/shell/serpantinum
    ../../modules/desktop/niri
    ../../modules/desktop/cursor
    ../../modules/services/codex.nix
    ../../modules/services/git.nix
    ../../modules/services/fastfetch
    ../../modules/services/kitty.nix
  ];

  home.username = "stender11";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    python3
    go
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    chromium
    inputs.tux-manager.packages.${pkgs.stdenv.hostPlatform.system}.default
    fuzzel
    xwayland-satellite
    (pkgs.mpvpaper.override {
      mpv = pkgs.mpv.override {
        youtubeSupport = false;
      };
    })
    unzip
    nodejs
    bun
    xh
    pgcli
    (pkgs.antigravity-ide or pkgs.antigravity)
    # opencode
    # opencode-desktop
  ];
}
