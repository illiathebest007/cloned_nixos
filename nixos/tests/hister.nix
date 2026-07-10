{ lib, pkgs, ... }:
let
  configPathConfig = pkgs.writeText "hister-config.yml" ''
    app:
      title: NixOS Hister Config Path
      search_url: https://config.example.invalid/?q={query}
    hotkeys:
      web:
        alt+c: open_query_in_search_engine
  '';
in
{
  name = "hister";

  meta = {
    maintainers = with lib.maintainers; [ _4evy ];
  };

  nodes.machine = {
    environment.systemPackages = [ pkgs.jq ];

    systemd.tmpfiles.settings."10-hister-env"."/run/hister.env"."f" = {
      mode = "0600";
      user = "root";
      group = "root";
      argument = "HISTER__APP__ACCESS_TOKEN=test-token";
    };

    services.hister = {
      enable = true;
      port = 4433;
      environmentFile = "/run/hister.env";
      settings = {
        app = {
          log_level = "debug";
          title = "NixOS Hister";
          search_url = "https://search.example.invalid/?q={query}";
          open_results_on_new_tab = true;
        };
        hotkeys.web."alt+n" = "open_query_in_search_engine";
      };
    };
  };

  nodes.config_file = {
    environment.systemPackages = [ pkgs.jq ];

    services.hister = {
      enable = true;
      port = 4434;
      configPath = configPathConfig;
    };
  };

  nodes.custom_data_dir = {
    environment.systemPackages = [ pkgs.jq ];

    services.hister = {
      enable = true;
      port = 4435;
      dataDir = "/srv/hister-data";
      settings.app.title = "NixOS Hister Custom Data";
    };
  };

  testScript = ''
    start_all()

    with subtest("inline settings"):
        machine.wait_for_unit("hister.service")
        machine.wait_for_open_port(4433)
        machine.succeed("curl -fsS http://localhost:4433/ >/dev/null")
        machine.succeed("test $(stat -c %a /var/lib/hister) = 750")
        machine.succeed("test $(stat -c %a /run/hister) = 750")
        machine.succeed("test -s /run/hister/config.yml")
        machine.succeed("test -s /run/hister/tui.yaml")
        machine.succeed("test -s /var/lib/hister/db.sqlite3")
        machine.succeed("test -s /var/lib/hister/.secret_key")
        machine.succeed("test -s /var/lib/hister/rules.json")
        machine.succeed(
            "curl -fsS http://localhost:4433/api/config"
            + " | jq -e "
            + "'"
            + '.baseUrl == "http://127.0.0.1:4433"'
            + ' and .title == "NixOS Hister"'
            + ' and .searchUrl == "https://search.example.invalid/?q={query}"'
            + ' and .openResultsOnNewTab == true'
            + ' and .hotkeys."alt+n" == "open_query_in_search_engine"'
            + ' and .authMode == "token"'
            + "'"
        )
        machine.fail("journalctl -u hister.service | grep -F 'Failed to create tui.yaml'")

    with subtest("configPath"):
        config_file.wait_for_unit("hister.service")
        config_file.wait_for_open_port(4434)
        config_file.succeed("curl -fsS http://localhost:4434/ >/dev/null")
        config_file.succeed("test $(stat -c %a /run/hister) = 750")
        config_file.succeed("grep -F 'NixOS Hister Config Path' /run/hister/config.yml")
        config_file.succeed("test -s /run/hister/tui.yaml")
        config_file.succeed("test -s /var/lib/hister/db.sqlite3")
        config_file.succeed("test -s /var/lib/hister/.secret_key")
        config_file.succeed("test -s /var/lib/hister/rules.json")
        config_file.succeed(
            "curl -fsS http://localhost:4434/api/config"
            + " | jq -e "
            + "'"
            + '.baseUrl == "http://127.0.0.1:4434"'
            + ' and .title == "NixOS Hister Config Path"'
            + ' and .searchUrl == "https://config.example.invalid/?q={query}"'
            + ' and .hotkeys."alt+c" == "open_query_in_search_engine"'
            + ' and .authMode == "none"'
            + "'"
        )
        config_file.fail("journalctl -u hister.service | grep -F 'Failed to create tui.yaml'")

    with subtest("custom dataDir"):
        custom_data_dir.wait_for_unit("hister.service")
        custom_data_dir.wait_for_open_port(4435)
        custom_data_dir.succeed("curl -fsS http://localhost:4435/ >/dev/null")
        custom_data_dir.succeed("test $(stat -c %U:%G:%a /srv/hister-data) = hister:hister:750")
        custom_data_dir.succeed("test $(stat -c %a /run/hister) = 750")
        custom_data_dir.succeed("test -s /run/hister/config.yml")
        custom_data_dir.succeed("test -s /run/hister/tui.yaml")
        custom_data_dir.succeed("test -s /srv/hister-data/db.sqlite3")
        custom_data_dir.succeed("test -s /srv/hister-data/.secret_key")
        custom_data_dir.succeed("test -s /srv/hister-data/rules.json")
        custom_data_dir.succeed("test ! -e /var/lib/hister")
        custom_data_dir.succeed(
            "curl -fsS http://localhost:4435/api/config"
            + " | jq -e "
            + "'"
            + '.baseUrl == "http://127.0.0.1:4435"'
            + ' and .title == "NixOS Hister Custom Data"'
            + ' and .authMode == "none"'
            + "'"
        )
        custom_data_dir.fail("journalctl -u hister.service | grep -F 'Failed to create tui.yaml'")
  '';
}
