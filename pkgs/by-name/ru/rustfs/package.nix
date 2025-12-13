{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpm,
  pnpmConfigHook,
  nodejs,
  rustPlatform,
  protobuf,
  cacert,
  nixosTests,
}:

let
  console = stdenv.mkDerivation (finalAttrs: {
    pname = "rustfs-console";
    version = "0.1.12";
    __structuredAttrs = true;
    __darwinAllowLocalNetworking = true;

    src = fetchFromGitHub {
      owner = "rustfs";
      repo = "console";
      tag = "v${finalAttrs.version}";
      hash = "sha256-rdyKk11nWdb4aUjncvobr12KKCg7F2CZDpmu2QUQd8c=";
    };

    pnpmDeps = fetchPnpmDeps {
      inherit (finalAttrs) pname version src;
      fetcherVersion = 4;
      hash = "sha256-OUomKP5/bXzCFNx9z6Wd+ceqGOfBwpNA8Z5dxgta1Eo=";
    };

    nativeBuildInputs = [
      nodejs
      pnpm
      pnpmConfigHook
    ];

    buildPhase = ''
      pnpm run build
    '';

    installPhase = ''
      runHook preInstall
      cp -r out/. $out/
      runHook postInstall
    '';
  });
in
rustPlatform.buildRustPackage rec {
  pname = "rustfs";
  version = "1.0.0-beta.8";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "rustfs";
    repo = "rustfs";
    tag = version;
    hash = "sha256-OkkTmAEpk8KlsH+KzIFr6Z3wJB/JUaaqpnYSpBZj+6g=";
  };

  postPatch = ''
    rm -rf ./rustfs/static
    cp -rL ${console} ./rustfs/static
  '';

  cargoHash = "sha256-xFcBfmJSECMykrzAoWYhA+75V9qlTwVKQYhT3BSY1n0=";

  nativeBuildInputs = [
    protobuf
    cacert
  ];

  env = {
    RUSTFLAGS = "--cfg tokio_unstable";
    # reqwest loads CA certs even if not used during tests
    SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";
  };

  # Only build the main rustfs binary
  cargoBuildFlags = "-p rustfs";
  cargoTestFlags = "-p rustfs";

  checkFlags = [
    "--skip=storage::concurrent_get_object_test::tests::test_concurrent_request_tracking"
    "--skip=storage::sse::tests::test_sse_encryption_omits_kms_header_for_sse_s3_objects"
    "--skip=admin::handlers::health::tests::test_build_health_payload_includes_degraded_reasons"
    "--skip=admin::handlers::health::tests::test_build_health_response_parts_get_includes_payload"
    "--skip=admin::handlers::health::tests::test_build_health_response_parts_readiness_marks_kms_not_ready"
  ];

  passthru.tests = {
    inherit (nixosTests) rustfs;
  };

  meta = {
    description = "S3-compatible high-performance object storage system supporting migration and coexistence with other S3-compatible platforms such as MinIO and Ceph";
    homepage = "https://github.com/rustfs/rustfs";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ marcel ];
    mainProgram = "rustfs";
  };
}
