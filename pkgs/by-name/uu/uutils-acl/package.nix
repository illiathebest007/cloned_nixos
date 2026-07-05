{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "uutils-acl";
  version = "0.0.1-unstable-2026-07-02";

  src = fetchFromGitHub {
    owner = "uutils";
    repo = "acl";
    rev = "464d2795da6a2741e95ea5b906c8b254356962ce";
    hash = "sha256-Dt12KQoR+Qjk1FTtkey55nutT1iDO9kN1Pn/Z33UnBs=";
  };

  cargoHash = "sha256-+O1amlX2aJ2v60yGEdU3SbOm3Bh8nNhgJX93DUo39xE=";

  cargoBuildFlags = [ "--workspace" ];

  checkFlags = [
    # Operation not supported
    "--skip=common::util::tests::test_compare_xattrs"
    # assertion failed
    "--skip=test_setfacl::test_invalid_arg"
  ];

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Rust reimplementation of the acl project";
    homepage = "https://github.com/uutils/acl";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ kyehn ];
    platforms = lib.platforms.unix;
  };
})
