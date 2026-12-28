{
  config,
  lib,
  hostContext,
  ...
}: let
  inherit (hostContext) username;
  cfg = config.addon.orbstack;
in {
  options.addon.orbstack.enable =
    lib.mkEnableOption "OrbStack";

  config = lib.mkIf cfg.enable {
    homebrew.casks = ["orbstack"];

    # OrbStack writes to ~/.zprofile, but Home Manager sets ZDOTDIR elsewhere.
    home-manager.users.${username}.programs.zsh.profileExtra = ''
      if [[ -r "$HOME/.orbstack/shell/init.zsh" ]]; then
        source "$HOME/.orbstack/shell/init.zsh"
      fi
    '';
  };
}
