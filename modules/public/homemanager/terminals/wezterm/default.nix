{packageSets, ...}: {
  programs.wezterm = {
    # FIXME: Use stable until WezTerm's bundled Cairo builds with Clang 22+ on Darwin.
    package = packageSets.stable.wezterm;

    enable = true;
    # FIXME: temporarily disable because of neovim in tmux open terminal print chao message
    # https://github.com/wez/wezterm/issues/5007
    enableZshIntegration = false;
    extraConfig = builtins.readFile ./wezterm.lua;
  };
}
