{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  nodejs,
  yarn-berry_4,
}:
let
  yarn-berry = yarn-berry_4;
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "napi-rs-cli";
  version = "3.7.2";

  __structuredAttrs = true;
  strictDeps = true;

  missingHashes = ./missing-hashes.json;

  src = fetchFromGitHub {
    owner = "napi-rs";
    repo = "napi-rs";
    tag = "@napi-rs/cli@${finalAttrs.version}";
    hash = "sha256-nsX1GzaQGLaJWplTVMSJf7UnZkeBLpZRpmPtRG9WdM4=";
  };

  yarnOfflineCache = yarn-berry.fetchYarnBerryDeps {
    inherit (finalAttrs) src missingHashes;
    hash = "sha256-Twfq/At50GnrbCf0Jf89VDAwcXuT6ziZ7hfvPn1wPnc=";
  };

  nativeBuildInputs = [
    makeWrapper
    nodejs
    yarn-berry
    yarn-berry.yarnBerryConfigHook
  ];

  buildPhase = ''
    runHook preBuild

    yarn workspace @napi-rs/cli build

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin" "$out/lib/napi-rs-cli"

    cp -r cli/dist "$out/lib/napi-rs-cli"
    cp -r node_modules "$out/lib/napi-rs-cli"

    # Remove workspace symlinks that point to non-existent paths
    find "$out/lib/napi-rs-cli/node_modules" -type l ! -exec test -e {} \; -delete

    makeWrapper ${lib.getExe nodejs} "$out/bin/napi" \
      --add-flags "$out/lib/napi-rs-cli/dist/cli.js" \
      --set NODE_PATH "$out/lib/napi-rs-cli/node_modules"

    runHook postInstall
  '';

  env = {
    # Don't run native module build scripts - the CLI doesn't need them
    YARN_ENABLE_SCRIPTS = "0";
  };

  meta = {
    description = "CLI tools for napi-rs";
    mainProgram = "napi";
    homepage = "https://napi.rs";
    changelog = "https://napi.rs/changelog/napi-cli";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [
      winter
      naxdy
    ];
    inherit (nodejs.meta) platforms;
  };
})
