{ config, lib, pkgs, ... }:
let
  themeName = "Windows-11-Dark";
  themeSource = ./themes/dark;
  cursor = config.home.pointerCursor;
  theme = pkgs.runCommand "${themeName}-cursors" {
    nativeBuildInputs = [ pkgs.win2xcur ];
  } ''
    theme="$out/share/icons/${themeName}"
    mkdir -p "$theme/cursors"
    win2xcurtheme ${themeSource}/Install.inf -o "$theme/cursors"
    # The theme converter only maps roles that have standard Xcursor names.
    win2xcur ${themeSource}/{pin,person}.cur -o "$theme/cursors"

    cat > "$theme/index.theme" <<'EOF'
    [Icon Theme]
    Name=Windows 11 Dark by Jepri Creations
    Comment=Windows 11 Cursors Concept Dark
    Example=left_ptr
    EOF
  '';
in
{
  home.pointerCursor = {
    name = themeName;
    package = theme;
    size = 32;
    x11.enable = true;
  };

  dconf.settings."org/gnome/desktop/interface" = {
    cursor-theme = cursor.name;
    cursor-size = cursor.size;
  };

  xdg.configFile."niri/config.kdl".text = lib.mkAfter ''
    cursor {
        xcursor-theme ${builtins.toJSON cursor.name}
        xcursor-size ${toString cursor.size}
    }
  '';
}
