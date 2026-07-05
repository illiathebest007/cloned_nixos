{
  lib,
  stdenv,
  capnproto,
  cctools,
  fetchFromGitHub,
  installShellFiles,
  llvmPackages,
  nix-update-script,
  protobuf,
  rustPlatform,
  xcbuild,
  zig_0_15,
}:
let
  pname = "turbo-unwrapped";
  version = "2.10.3";

  ghostty-src = fetchFromGitHub {
    owner = "ghostty-org";
    repo = "ghostty";
    rev = "fdbf9ff3a31d7531b691cb49c98fc465a1a503a0";
    hash = "sha256-TW2dtJ1wZGtdyqQ4YAsfjbTLURhMISIMNK0c0aIy1xM=";
  };
  ghostty-deps = zig_0_15.fetchDeps {
    inherit pname version;
    src = ghostty-src;
    fetchAll = true;
    hash = "sha256-Na4JeX21arTTk6ipTL4S1ycCopHoCuX3mXDbvPnJOAQ=";
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  inherit pname version;

  src = fetchFromGitHub {
    owner = "vercel";
    repo = "turborepo";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Bpiau++J5UintThirwzM7ssUtJWjvT4AGybJYjVoU2s=";
  };

  cargoHash = "sha256-4cCpPmrmzVPUco6MirBl7R02XRMV/heQnbP3IzKd62o=";

  nativeBuildInputs = [
    capnproto
    installShellFiles
    protobuf
    zig_0_15.hook
  ]
  # https://github.com/vercel/turbo/blob/ea740706e0592b3906ab34c7cfa1768daafc2a84/CONTRIBUTING.md#linux-dependencies
  ++ lib.optionals stdenv.hostPlatform.isLinux [ llvmPackages.bintools ]
  # Tools required for building `libghostty-vt-sys` on darwin.
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    cctools
    xcbuild
  ];

  dontUseZigBuild = true;
  dontUseZigCheck = true;
  dontUseZigInstall = true;

  env = {
    # Use vendored ghostty source and dependencies.
    GHOSTTY_SOURCE_DIR = ghostty-src;
    GHOSTTY_ZIG_SYSTEM_DIR = ghostty-deps;
    # nightly features are used
    RUSTC_BOOTSTRAP = 1;
  };

  cargoBuildFlags = [
    "--package"
    "turbo"
  ];

  # Browser tests time out with chromium and google-chrome
  doCheck = false;

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd turbo \
      --bash <($out/bin/turbo completion bash) \
      --fish <($out/bin/turbo completion fish) \
      --zsh <($out/bin/turbo completion zsh)
  '';

  passthru = {
    updateScript = nix-update-script {
      extraArgs = [
        "--use-github-releases"
      ];
    };
  };

  meta = {
    description = "High-performance build system for JavaScript and TypeScript codebases";
    homepage = "https://turbo.build/";
    changelog = "https://github.com/vercel/turborepo/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [
      getchoo
      hythera
    ];
    mainProgram = "turbo";
  };
})
