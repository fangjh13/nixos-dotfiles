{
  config,
  hostContext,
  ...
}: {
  imports = [
    ./secrets
    ../../modules/public/secrets/llm
  ];

  home-manager.users.${hostContext.username}.imports = [./home.nix];

  time.timeZone = "Asia/Shanghai";

  homebrew.casks = [
    "utm"
    "pixpin"
    "synology-drive"
    # "markedit"  1.37.0 need macOS 26 (Tahoe)
    "obsidian"
    "logseq-og"
    "antigravity"
    "chatgpt"
  ];

  addon.hammerspoon.enable = true;
  addon.karabiner-elements.enable = true;
  addon.input-method.enable = true;
  addon.orbstack.enable = true;

  addon.mihomo = {
    enable = true;
    configFile = config.sops.secrets."mihomo-config".path;
  };

  addon.wireguard = {
    enable = true;
    interfaces.wg0 = {
      configFile = config.sops.secrets."wg0.conf".path;
      refreshEndpoints = true;
    };
  };

  system.stateVersion = 6;
  system.defaults.finder._FXShowPosixPathInTitle = false;
}
