{
  lib,
  stdenv,
  buildPackages,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  pkg-config,
  openssl,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "geode-cli";
  version = "3.7.4";

  geode = "${stdenv.hostPlatform.emulator buildPackages} $out/bin/geode${stdenv.hostPlatform.extensions.executable}";

  src = fetchFromGitHub {
    owner = "geode-sdk";
    repo = "cli";
    tag = "v${finalAttrs.version}";
    hash = "sha256-OJPAwFi4ffSYyHreKubICxiTlTCsfKNoYbJj2r+/0n8=";
  };

  cargoHash = "sha256-X8fiKuhEszGbeVV9n6rrNEbGcTzmp3DCprI6cJPN+VY=";

  nativeBuildInputs = [
    pkg-config
    installShellFiles
  ];

  buildInputs = [
    openssl
  ];

  # nushell completions are awaiting a new release with the merged nushell completion changes
  postFixup = lib.optionalString (stdenv.hostPlatform.emulatorAvailable buildPackages) ''
    installShellCompletion --cmd geode \
      --fish <(${finalAttrs.geode} completions fish) \
      --bash <(${finalAttrs.geode} completions bash) \
      --zsh <(${finalAttrs.geode} completions zsh)

    installManPage --name geode.1 <(${finalAttrs.geode} generate-manpage)
  '';

  __structuredAttrs = true;

  meta = {
    description = "Command-line utilities for working with geode";
    homepage = "https://github.com/geode-sdk/cli";
    changelog = "https://github.com/geode-sdk/cli/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.boost;
    maintainers = with lib.maintainers; [ not-a-cowfr ];
    mainProgram = "geode";
  };
})
