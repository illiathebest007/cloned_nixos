{
  lib,
  fetchFromGitHub,
  rustPlatform,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cpc";
  version = "4.2.0";

  src = fetchFromGitHub {
    owner = "probablykasper";
    repo = "cpc";
    tag = "v${finalAttrs.version}";
    hash = "sha256-i0mbEwIk+M9KDFBqkNfg6vfC0ddKzzDo2xxyFrNfVwI=";
  };

  cargoHash = "sha256-mcvc6meUQqOS2miImi3LRNNc0kQsUSjkF6RnQuIZKF4=";

  meta = {
    mainProgram = "cpc";
    description = "Text calculator with support for units and conversion";
    homepage = "https://github.com/probablykasper/cpc";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [
      s0me1newithhand7s
    ];
  };
})
