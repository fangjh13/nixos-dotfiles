{pkgs, ...}:
with pkgs; [
  # archives
  zip
  unzip
  _7zz-rar
  xz
  zstd

  # utils
  htop
  tree
  moreutils # sponge chronic errno ...
  ripgrep # recursively searches directories for a regex pattern
  yq-go # yaml processor https://github.com/mikefarah/yq
  tokei # count code, quickly
  android-tools
  fastfetch
  ncdu # disk usage analyzer
  tlrc # Official `tldr` client written in Rust
  duf # `df` alternative
  glow # markdown viewer on CLI
  ffmpeg
  (import ./scripts/image-processor.nix {inherit pkgs;})

  # secrets tools use with sops-nix
  sops
  age
  ssh-to-age

  # db related
  sqlite
  # litecli # sqlite
  # mycli # mysql
  # pgcli # postgresql
  # iredis # redis

  # cloud native
  kubectl
  kubeconform # Kubernetes manifests validator
  docker-compose
  devspace
]
