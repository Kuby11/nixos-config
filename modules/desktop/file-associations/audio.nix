{ lib, ... }:
{
  imports = [ ./vlc.nix ];

  xdg.mime.defaultApplications = lib.genAttrs [
    "audio/aac"
    "audio/flac"
    "audio/mp4"
    "audio/mpeg"
    "audio/ogg"
    "audio/vnd.wave"
    "audio/webm"
    "audio/x-ms-wma"
  ] (_: "vlc.desktop");
}
