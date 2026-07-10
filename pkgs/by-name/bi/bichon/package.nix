{
  lib,
  fetchFromGitHub,
  rustPlatform,
  fetchPnpmDeps,
  pnpm,
  pnpmConfigHook,
  nodejs,
  openssl,
  pkg-config,
  versionCheckHook,
  nix-update-script,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "bichon";
  version = "1.6.1";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "rustmailer";
    repo = "bichon";
    tag = finalAttrs.version;
    hash = "sha256-IWtJ/FUAysAasfNowQZfewhx2brzXGSW4EZtQbijlfE=";
  };

  cargoHash = "sha256-mbomPPYi1g9WVA3BjGmc+yl5kSAJ7R6rhXLyASMdvug=";

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    sourceRoot = "${finalAttrs.src.name}/web";
    fetcherVersion = 3;
    hash = "sha256-7EkSYTUXOtYewvOoKJiOSNmpowJj27/Ea8PAcebJCzA=";
  };
  pnpmRoot = "web";

  nativeBuildInputs = [
    nodejs
    pnpmConfigHook
    pnpm
    pkg-config
  ];

  buildInputs = [
    openssl
  ];

  env.GIT_HASH = finalAttrs.src.rev;

  preBuild = ''
    # Build web frontend before rust build
    pushd web
    pnpm run build
    popd

    # Just sets the GIT_HASH variable for builds, we set it above so we don't need git
    rm crates/server/build.rs
  '';

  # The tests are flaky and some require the network
  doCheck = false;

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  # `bichon-server` doesn't have a `--version` option but `bichon-cli` does.
  versionCheckProgram = "${placeholder "out"}/bin/bichon-cli";

  passthru.updateScript = nix-update-script { };

  meta = {
    changelog = "https://github.com/rustmailer/bichon/releases/tag/${finalAttrs.version}";
    description = "Lightweight, high-performance Rust email archiver with WebUI";
    homepage = "https://github.com/rustmailer/bichon";
    license = with lib.licenses; [ agpl3Only ];
    maintainers = with lib.maintainers; [ pyrox0 ];
    mainProgram = "bichon-server";
    platforms = lib.platforms.linux;
  };
})
