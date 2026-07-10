{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
  testers,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "woxi";
  version = "0.1.0";

  __structuredAttrs = true;
  strictDeps = true;
  enableParallelBuilding = true;

  # https://github.com/ad-si/Woxi
  src = fetchFromGitHub {
    owner = "ad-si";
    repo = "Woxi";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ra7IEPhics8BhBpQpjqSIYRlgETAquGCyuqiDopFNxE=";
  };

  cargoHash = "sha256-CW59x2a/n6rFhdJjIBz5TwkX9Bg3dE/1mH/IZh/LFZI=";

  useNextest = true;

  passthru = {
    updateScript = nix-update-script { };
    tests.version = testers.testVersion {
      package = finalAttrs.finalPackage;
      version = "v${finalAttrs.version}";
    };
  };

  meta = {
    description = "Wolfram Language interpreter implemented in Rust";
    homepage = "https://woxi.ad-si.com/";
    license = lib.licenses.agpl3Plus;
    maintainers = with lib.maintainers; [
      Dietr1ch
    ];
    mainProgram = "woxi";
    platforms = lib.platforms.unix;
  };
})
