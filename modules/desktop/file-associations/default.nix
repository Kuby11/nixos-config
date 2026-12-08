{
  # NixOS defaults allow per-user MIME preferences to take precedence.
  imports = [
    ./archives.nix
    ./audio.nix
    ./disk-images.nix
    ./fonts.nix
    ./images.nix
    ./office.nix
    ./pdf.nix
    ./text.nix
    ./video.nix
  ];
}
