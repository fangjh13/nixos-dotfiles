{
  config,
  hostContext,
  inputs,
  ...
}: {
  imports = [
    ./secrets
    ../../modules/public/secrets/llm
  ];

  home-manager.users.${hostContext.username}.imports = [./home.nix];

  time.timeZone = "Asia/Singapore";

  nix-homebrew.taps."hovancik/homebrew-stretchly" = inputs.homebrew-stretchly;

  homebrew.casks = [
    "utm"
    "pixpin"
    "synology-drive"
    "obsidian"
    "logseq-og"
    "wechat"
    "telegram"
    "feishu"
    "apifox"
    "chatgpt"
    "iina"
    "hiddenbar"
    "workbuddy-cn"
    "deepseek-harness"
    # Reminds you to take regular breaks
    {
      name = "hovancik/stretchly/stretchly";
      postinstall = ''
        /usr/bin/xattr -r -d com.apple.quarantine /Applications/Stretchly.app
      '';
    }
  ];
  homebrew.brews = [
    "mole"
  ];

  addon.hammerspoon.enable = true;
  addon.karabiner-elements.enable = true;
  addon.input-method.enable = true;
  addon.orbstack.enable = true;
  addon.frpc.enable = true;
  addon.mihomo.enable = true;
  addon.wireguard = {
    enable = true;
    interfaces.wg0 = {
      configFile = config.sops.secrets."wg0.conf".path;
      refreshEndpoints = true;
    };
  };

  system.stateVersion = 6;
}
