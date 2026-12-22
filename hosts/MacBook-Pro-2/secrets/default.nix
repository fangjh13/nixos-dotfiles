{...}: {
  sops.secrets."frpc-config" = {
    sopsFile = ./frpc.toml;
    format = "binary";
    owner = "root";
    group = "wheel";
    mode = "0400";
  };

  sops.secrets."wg-pmind-mac.conf" = {
    sopsFile = ./wg-pmind-mac.conf;
    format = "ini";
    key = "";
    owner = "root";
    group = "wheel";
    mode = "0400";
  };
}
