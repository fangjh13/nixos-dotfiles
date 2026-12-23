{...}: {
  sops.secrets."frpc-config" = {
    sopsFile = ./frpc.toml;
    format = "binary";
    owner = "root";
    group = "wheel";
    mode = "0400";
  };

  sops.secrets."wg0.conf" = {
    sopsFile = ./wg0.conf;
    format = "ini";
    key = "";
    owner = "root";
    group = "wheel";
    mode = "0400";
  };
}
