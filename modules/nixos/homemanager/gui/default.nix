{
  desktopTerminal,
  pkgs,
  ...
}: {
  imports = [
    ./local-fonts
    ./fcitx5
    ./xdg
    ./rofi
    ./catppuccin
    ./qt
    ./gtk
    ./hyprland
    ./apps
    desktopTerminal.module
  ];

  home.pointerCursor = {
    enable = true;
    size = 18;
  };

  programs.zathura = {
    enable = true;
    package = pkgs.zathura.override {
      useMupdf = true;
    };
    options.selection-clipboard = "clipboard";
  };

  # Enable udiskie for automounting drives
  services.udiskie.enable = true;
}
