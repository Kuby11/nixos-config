{
  xdg.configFile."fastfetch/config.jsonc" = {
    text = builtins.replaceStrings [ "@logo@" ] [ "${./logo.txt}" ] (builtins.readFile ./config.jsonc);
    force = true;
  };
}
