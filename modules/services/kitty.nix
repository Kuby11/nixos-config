{ ... }:
{
  programs.kitty = {
    enable = true;
    settings = {
      cursor_trail = 3;
      cursor_trail_decay = "0.1 0.4";
      cursor_trail_start_threshold = 2;
      confirm_os_window_close = 0;
      background_opacity = "0.50";
      dynamic_background_opacity = true;
    };
    font = {
      name = "JetBrainsMono Nerd Font";
      size = 12;
    };
  };
}
