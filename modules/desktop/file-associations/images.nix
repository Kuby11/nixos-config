{ lib, pkgs, ... }:
let
  loupe = pkgs.loupe.overrideAttrs (previous: {
    postPatch = (previous.postPatch or "") + ''
      substituteInPlace src/widgets/window.ui --replace-fail \
        '<template class="LpWindow" parent="AdwApplicationWindow">' \
        '<template class="LpWindow" parent="AdwApplicationWindow">
          <style><class name="media-viewer" /></style>'

      # Let the window background show around images in the viewer canvas.
      substituteInPlace src/widgets/image/rendering.rs --replace-fail \
        '        // Add background
              snapshot.append_color(
                  &self.background_color(),
                  &graphene::Rect::new(0., 0., widget_width as f32, widget_height as f32),
              );' \
        '        if obj.ancestor(crate::widgets::LpImageView::static_type()).is_none() {
                  snapshot.append_color(
                      &self.background_color(),
                      &graphene::Rect::new(0., 0., widget_width as f32, widget_height as f32),
                  );
              }'

      cat >> data/resources/style.css <<'CSS'

      window.media-viewer:not(.fullscreen) {
        background-color: color-mix(in srgb, var(--window-bg-color) 72%, transparent);
      }
      CSS
    '';
  });
in
{
  home-manager.users.stender11.home.packages = [ loupe ];

  # Make Loupe's launcher part of the D-Bus configuration tracked by NixOS.
  services.dbus.packages = [ loupe ];

  xdg.mime.defaultApplications = lib.genAttrs [
    "image/avif"
    "image/bmp"
    "image/gif"
    "image/heic"
    "image/heif"
    "image/jpeg"
    "image/png"
    "image/svg+xml"
    "image/tiff"
    "image/webp"
  ] (_: "org.gnome.Loupe.desktop");
}
