{
  config,
  lib,
  pkgs,
  hostContext,
  ...
}: let
  cfg = config.addon.wireguard;
  isDarwin = hostContext.platform == "darwin";
  refreshInterval = 30;

  refreshEndpoints = pkgs.writeShellApplication {
    name = "wireguard-refresh-endpoints";
    runtimeInputs = [pkgs.coreutils pkgs.gawk pkgs.wireguard-tools];
    text = builtins.readFile ./wireguard-refresh-endpoints.sh;
  };

  refreshJobs = makeJob:
    lib.mapAttrs' (name: interface:
      lib.nameValuePair "wireguard-refresh-${name}" (makeJob name interface))
    (lib.filterAttrs (_: interface: interface.refreshEndpoints) cfg.interfaces);

  refreshCommand = name: interface: [(lib.getExe refreshEndpoints) name interface.configFile];

  startTunnel = pkgs.writeShellScript "wireguard-up" ''
    set -eu
    config_file=$1

    # sops-nix may still be installing secrets when launchd starts the job.
    if [[ ! -f "$config_file" ]]; then
      echo "Waiting for WireGuard configuration: $config_file" >&2
      exit 1
    fi

    case "$(/usr/bin/stat -L -f '%u:%Lp' "$config_file")" in
      0:400|0:600) ;;
      *)
        echo "WireGuard configuration must be owned by root with mode 0400 or 0600: $config_file" >&2
        exit 1
        ;;
    esac

    # The Darwin wg-quick process waits for its route monitor under launchd.
    exec ${lib.getExe' pkgs.wireguard-tools "wg-quick"} up "$config_file"
  '';
in {
  options.addon.wireguard = {
    enable = lib.mkEnableOption "WireGuard tools and automatic tunnel startup";

    interfaces = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          configFile = lib.mkOption {
            type = lib.types.str;
            example = "/run/secrets/wg0.conf";
            description = ''
              Absolute runtime path to a trusted, root-owned wg-quick configuration
              with mode 0400 or 0600. On macOS, the basename must be the interface
              name followed by .conf.
            '';
          };

          refreshEndpoints = lib.mkEnableOption "periodic DNS refresh for WireGuard peer endpoints";
        };
      });
      default = {};
      description = "WireGuard interfaces to bring up during boot.";
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      assertions =
        [
          {
            assertion = cfg.interfaces != {};
            message = "addon.wireguard.enable requires at least one interface.";
          }
        ]
        ++ lib.mapAttrsToList (name: interface: {
          assertion =
            builtins.match "[a-zA-Z0-9_=+.-]{1,15}" name
            != null
            && name != "."
            && name != ".."
            && lib.hasPrefix "/" interface.configFile
            && !lib.hasPrefix "${builtins.storeDir}/" interface.configFile
            && !builtins.hasContext interface.configFile
            && (!isDarwin || builtins.baseNameOf interface.configFile == "${name}.conf");
          message = "addon.wireguard.interfaces.${name} requires a valid interface name and an absolute runtime configFile outside the Nix store. On macOS, the file must be named ${name}.conf.";
        })
        cfg.interfaces;
    }

    (lib.optionalAttrs (!isDarwin) {
      networking.wg-quick.interfaces =
        lib.mapAttrs (_: interface: {
          # The NixOS wg-quick module interpolates this path into a shell command.
          configFile = lib.escapeShellArg interface.configFile;
        })
        cfg.interfaces;

      systemd.services = refreshJobs (name: interface: {
        description = "Refresh WireGuard peer endpoints for ${name}";
        after = ["wg-quick-${name}.service"];
        serviceConfig.Type = "oneshot";
        script = "exec ${lib.escapeShellArgs (refreshCommand name interface)}";
      });

      systemd.timers = refreshJobs (name: _: {
        description = "Periodically refresh WireGuard peer endpoints for ${name}";
        wantedBy = ["timers.target"];
        timerConfig = {
          OnBootSec = "${toString refreshInterval}s";
          OnUnitInactiveSec = "${toString refreshInterval}s";
          AccuracySec = "1s";
        };
      });
    })

    (lib.optionalAttrs isDarwin {
      environment.systemPackages = [pkgs.wireguard-tools];

      # Use command so nix-darwin waits for /nix/store to mount before exec.
      launchd.daemons =
        lib.mapAttrs' (name: interface:
          lib.nameValuePair "wg-quick-${name}" {
            command = lib.escapeShellArgs [(toString startTunnel) interface.configFile];
            serviceConfig = {
              RunAtLoad = true;
              KeepAlive = true;
              ThrottleInterval = 10;
              Umask = 63;
            };
          })
        cfg.interfaces
        // refreshJobs (name: interface: {
          command = lib.escapeShellArgs (refreshCommand name interface);
          serviceConfig = {
            StartInterval = refreshInterval;
            StandardErrorPath = "/var/log/wireguard-refresh-${name}.log";
            Umask = 63;
          };
        });
    })
  ]);
}
