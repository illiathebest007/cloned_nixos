{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) types;
  cfg = config.services.nanobot;

  # Always /var/lib/<name> so systemd's StateDirectory owns the directory.
  stateDir = "/var/lib/${cfg.stateDirectoryName}";

  jsonFormat = pkgs.formats.json { };

  configJson = jsonFormat.generate "nanobot-config.json" (
    {
      gateway = {
        inherit (cfg) host port;
      };
    }
    // cfg.settings
  );
in
{
  options.services.nanobot = {
    enable = lib.mkEnableOption "nanobot gateway daemon";

    package = lib.mkPackageOption pkgs "nanobot" { };

    host = lib.mkOption {
      type = types.str;
      default = "127.0.0.1";
      example = "0.0.0.0";
      description = ''
        Address the nanobot gateway (WebUI + WebSocket channel) binds to.
        The gateway also exposes a health endpoint on a separate port.
      '';
    };

    port = lib.mkOption {
      type = types.port;
      default = 8765;
      description = ''
        TCP port the nanobot gateway WebUI listens on.
      '';
    };

    settings = lib.mkOption {
      type = jsonFormat.type;
      default = { };
      description = ''
        Additional nanobot configuration written to {file}`config.json`,
        merged on top of the {option}`services.nanobot.host` and
        {option}`services.nanobot.port` gateway settings.
        See <https://github.com/HKUDS/nanobot/blob/main/docs/configuration.md>
        for the available options (providers, model presets, channels, ...).
      '';
    };

    environmentFile = lib.mkOption {
      type = types.nullOr types.path;
      default = null;
      example = "/run/secrets/nanobot";
      description = ''
        Environment file loaded by the systemd service.

        nanobot resolves `''${VAR}` placeholders in
        {option}`services.nanobot.settings` from the process environment at
        startup, so put secrets here (e.g. `OPENAI_API_KEY=sk-...`) and
        reference them in the config as `"apiKey": "''${OPENAI_API_KEY}"`.
      '';
    };

    stateDirectoryName = lib.mkOption {
      type = types.str;
      default = "nanobot";
      description = ''
        Name of the subdirectory under {file}`/var/lib` used as nanobot's
        workspace and home.
      '';
    };

    openFirewall = lib.mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to open the firewall for the nanobot gateway, adding
        {option}`services.nanobot.port` to
        {option}`networking.firewall.allowedTCPPorts`.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.nanobot = {
      description = "nanobot lightweight AI agent gateway";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];

      environment = {
        HOME = stateDir;
        XDG_DATA_HOME = "${stateDir}/.local/share";
        XDG_CONFIG_HOME = "${stateDir}/.config";
      };

      serviceConfig = {
        ExecStart = "${lib.getExe cfg.package} gateway --config ${configJson}";
        EnvironmentFile = lib.optional (cfg.environmentFile != null) cfg.environmentFile;
        WorkingDirectory = stateDir;
        StateDirectory = cfg.stateDirectoryName;
        RuntimeDirectory = "nanobot";
        RuntimeDirectoryMode = "0755";
        DynamicUser = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
        DevicePolicy = "closed";
        LockPersonality = true;
        PrivateUsers = true;
        ProtectHome = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectControlGroups = true;
        ProtectProc = "invisible";
        ProtectClock = true;
        ProtectSystem = "strict";
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
        ];
        SystemCallArchitectures = "native";
        SystemCallFilter = [
          "@system-service"
          "~@privileged"
        ];
        CapabilityBoundingSet = "";
        UMask = "0077";
      };
    };

    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [ cfg.port ];
    };
  };

  meta.maintainers = with lib.maintainers; [ gdifolco ];
}
