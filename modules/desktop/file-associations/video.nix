{ lib, pkgs, ... }:
let
  showtime = pkgs.showtime.overrideAttrs (previous: {
    postPatch = (previous.postPatch or "") + ''
      substituteInPlace showtime/gtk/window.blp \
        --replace-fail 'template $Window: Adw.ApplicationWindow {' \
          'template $Window: Adw.ApplicationWindow {
            styles ["media-viewer"]' \
        --replace-fail 'black-background: true;' 'black-background: false;'

      substituteInPlace showtime/play.py \
        --replace-fail 'from functools import partial' 'from functools import partial
from pathlib import Path' \
        --replace-fail '    pipeline = play.props.pipeline' '    pipeline = play.props.pipeline

    # Scale software-decoded video before uploading textures to the VMware GPU.
    drm_drivers = {
        driver.resolve().name
        for driver in Path("/sys/class/drm").glob("renderD*/device/driver")
    }
    if drm_drivers == {"vmwgfx"}:
        monitor_sizes = [
            (monitor.get_geometry(), monitor.get_scale_factor())
            for monitor in picture.get_display().get_monitors()
        ]
        if monitor_sizes:
            max_width = max(geometry.width * scale for geometry, scale in monitor_sizes)
            max_height = max(geometry.height * scale for geometry, scale in monitor_sizes)
            pipeline.props.video_filter = Gst.parse_bin_from_description(
                f"videoscale ! capsfilter caps=\"video/x-raw,width=(int)[1,{max_width}],height=(int)[1,{max_height}]\"",
                True,
            )'

      cat >> showtime/gtk/style.css <<'CSS'

      window.media-viewer:not(.fullscreen) {
        background-color: color-mix(in srgb, var(--window-bg-color) 72%, transparent);
      }

      window.media-viewer.fullscreen {
        background-color: black;
      }
      CSS
    '';
  });
in
{
  home-manager.users.stender11.home.packages = [ showtime ];
  services.dbus.packages = [ showtime ];

  xdg.mime.defaultApplications = lib.genAttrs [
    "video/mp4"
    "video/mpeg"
    "video/ogg"
    "video/quicktime"
    "video/vnd.avi"
    "video/webm"
    "video/x-avi"
    "video/x-matroska"
    "video/x-msvideo"
    "video/x-ms-wmv"
  ] (_: "org.gnome.Showtime.desktop");
}
