{
  lib,
  ...
}:
let
  port = 8765;
in
{
  name = "nanobot";
  meta.maintainers = with lib.maintainers; [ gdifolco ];

  nodes.machine =
    { pkgs, ... }:
    {
      services.nanobot = {
        enable = true;
        inherit port;
        # The gateway needs a configured provider to boot; supply a dummy one
        # so the service starts and the health endpoint comes up. No real LLM
        # call is made by the test.
        settings = {
          providers.custom = {
            apiKey = "dummy-key-not-used-by-the-test";
            apiBase = "http://127.0.0.1:9/api";
          };
          modelPresets.primary = {
            label = "Primary";
            provider = "custom";
            model = "test-model";
            maxTokens = 128;
            contextWindowTokens = 1024;
          };
          agents.defaults.modelPreset = "primary";
        };
      };
    };

  testScript = ''
    machine.start()

    machine.wait_for_unit("nanobot.service")
    machine.wait_for_open_port(${toString port})

    # The gateway exposes a lightweight health endpoint on its port.
    machine.succeed("curl -fsS http://127.0.0.1:${toString port}/health | grep -F '\"status\":\"ok\"'")

    machine.shutdown()
  '';
}
