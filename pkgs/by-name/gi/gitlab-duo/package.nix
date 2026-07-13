{
  lib,
  stdenvNoCC,
  bun,
  fetchFromGitLab,
  makeBinaryWrapper,
  nix-update-script,
  nodejs_22,
  ripgrep,
  versionCheckHook,
  writableTmpDirAsHomeHook,
}:
let
  # `all` build mode compiles one binary per entry in SUPPORTED_TARGETS using
  # bun's cross-compilation targets (see packages/cli/scripts/lib/build_targets.ts).
  # We build only the host target, and pick the "baseline" variant on x86_64 so
  # the result runs on CPUs without AVX2 (bun's "modern" x64 target requires it).
  bunTarget =
    {
      x86_64-linux = "bun-linux-x64-baseline";
      aarch64-linux = "bun-linux-arm64";
      x86_64-darwin = "bun-darwin-x64-baseline";
      aarch64-darwin = "bun-darwin-arm64";
    }
    .${stdenvNoCC.hostPlatform.system}
      or (throw "gitlab-duo: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "gitlab-duo";
  version = "9.3.0";

  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitLab {
    group = "gitlab-org";
    owner = "editor-extensions";
    repo = "gitlab-lsp";
    tag = "v${finalAttrs.version}";
    hash = "sha256-D4WNlmZeMG47Y6AHcwk38PFrO0NMX9mxM781Jy7YDFM=";
  };

  # Upstream migrated from npm to bun (bun.lock) in v8.90.0. Vendor the fully
  # resolved node_modules via a fixed-output derivation running `bun install`.
  node_modules = stdenvNoCC.mkDerivation {
    pname = "${finalAttrs.pname}-node_modules";
    inherit (finalAttrs) version src;

    impureEnvVars = lib.fetchers.proxyImpureEnvVars ++ [
      "GIT_PROXY_COMMAND"
      "SOCKS_SERVER"
    ];

    nativeBuildInputs = [
      bun
      writableTmpDirAsHomeHook
    ];

    dontConfigure = true;

    buildPhase = ''
      runHook preBuild

      export BUN_INSTALL_CACHE_DIR=$(mktemp -d)
      bun install \
        --cpu="*" \
        --os="*" \
        --frozen-lockfile \
        --ignore-scripts \
        --no-progress

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      find . -type d -name node_modules -exec cp -R --parents {} $out \;

      runHook postInstall
    '';

    # Required: keeping store paths out of the FOD output keeps the hash stable.
    dontFixup = true;

    outputHash = "sha256-SgLb1b43FJ8EYdRrdkpgA6MgYcAZD56e2u+4y3mKbpI=";
    outputHashAlgo = "sha256";
    outputHashMode = "recursive";
  };

  nativeBuildInputs = [
    bun
    nodejs_22
    makeBinaryWrapper
    writableTmpDirAsHomeHook
  ];

  # Workspace packages export built `dist/` under the default condition and their
  # TypeScript sources under `_ts-source`. Upstream's release build relies on a
  # turbo remote cache to supply every dependency's `dist/`; offline we instead
  # bundle straight from source (as `dev:watch` does) by resolving the
  # `_ts-source` condition, so `build:binary` needs no prebuilt dependencies.
  postPatch = ''
    substituteInPlace packages/cli/scripts/lib/bun_compile.ts \
      --replace-fail "    '--minify'," "    '--minify',
    '--conditions',
    '_ts-source',"
  '';

  configurePhase = ''
    runHook preConfigure

    cp -R ${finalAttrs.node_modules}/. .
    patchShebangs node_modules
    patchShebangs packages/*/node_modules
    patchShebangs --build packages/cli/scripts

    runHook postConfigure
  '';

  env.ELECTRON_SKIP_BINARY_DOWNLOAD = "true";
  env.PUPPETEER_SKIP_DOWNLOAD = "true";
  # Do not embed ripgrep; the binary falls back to `rg` on PATH (wrapped below).
  env.SKIP_RIPGREP_BUNDLE = "1";
  env.SUPPORTED_TARGETS = bunTarget;

  buildPhase = ''
    runHook preBuild

    pushd packages/cli
    bun run build:binary
    popd

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    # Only the host target is built, so the glob resolves to a single binary.
    install -Dm755 packages/cli/bin/duo-* $out/bin/duo

    wrapProgram $out/bin/duo \
      --prefix PATH : ${lib.makeBinPath [ ripgrep ]}

    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgramArg = "--version";

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--subpackage"
      "node_modules"
    ];
  };

  meta = {
    changelog = "https://gitlab.com/gitlab-org/editor-extensions/gitlab-lsp/-/blob/main/CHANGELOG.md";
    description = "CLI for GitLab AI assistant";
    downloadPage = "https://gitlab.com/gitlab-org/editor-extensions/gitlab-lsp";
    homepage = "https://about.gitlab.com/gitlab-duo/";
    license = lib.licenses.mit;
    mainProgram = "duo";
    maintainers = with lib.maintainers; [ afontaine ];
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    platforms = [
      "aarch64-linux"
      "x86_64-linux"
      "aarch64-darwin"
      "x86_64-darwin"
    ];
  };
})
