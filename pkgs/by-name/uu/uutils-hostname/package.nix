{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "uutils-hostname";
  version = "0-unstable-2026-07-02";

  src = fetchFromGitHub {
    owner = "uutils";
    repo = "hostname";
    rev = "e30b8c81bd88e7fee2a7794eddddd256d82686b7";
    hash = "sha256-1B7ktNMO/5avE+nJWrM6qcIdS98wuLocRO8zaWB7eLw=";
  };

  cargoHash = "sha256-Tv2NVX6bXa2+706FUaTb8TB0JE+5a1ZSOWdU3LpPWiQ=";

  cargoBuildFlags = [ "--package uu_hostname" ];

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Rust reimplementation of the hostname project";
    homepage = "https://github.com/uutils/hostname";
    license = lib.licenses.mit;
    mainProgram = "hostname";
    maintainers = with lib.maintainers; [ kyehn ];
    platforms = lib.platforms.unix;
  };
})
