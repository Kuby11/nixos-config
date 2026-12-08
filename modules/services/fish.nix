{...}:
{
  programs.direnv.enable = true;

  programs.fish = {
    enable = true;
    shellAliases = {
      ff = "fastfetch";
    };
  };
}
