{
  fetchgit,
  fieldSize ? 2048,
  lib,
  stdenv,
  useAssemblyBackendIfAvailable ? true,
  nix-update-script,
}:
let
  filename = "libhighctidh_${toString fieldSize}.so";
in
stdenv.mkDerivation (finalAttrs: {
  pname = "libhighctidh_${toString fieldSize}";
  version = "1.0.2025051200";

  __structuredAttrs = true;
  strictDeps = true;

  src = fetchgit {
    url = "https://codeberg.org/vula/highctidh.git";
    rev = "v${finalAttrs.version}";
    hash = "sha256-wGJv9UHAFfCOpTrr8THVk0DC+JUtj3gYYOf6o3EaSqg=";
  };

  sourceRoot = "${finalAttrs.src.name}/src";

  buildFlags = [ filename ];

  doCheck = true;
  checkTarget = lib.concatStringsSep " " [
    "testrandom"
    "test${toString fieldSize}"
  ];

  installPhase = ''
    $preInstall

    mkdir -p $out/include/libhighctidh
    cp *.h $out/include/libhighctidh

    mkdir -p $out/lib
    cp ${filename} $out/lib

    $postInstall
  '';

  env =
    lib.optionalAttrs (!useAssemblyBackendIfAvailable) {
      HIGHCTIDH_PORTABLE = "1";
    }
    // lib.optionalAttrs stdenv.cc.isGNU {
      NIX_CFLAGS_COMPILE = "-Wno-error=maybe-uninitialized";
    };

  passthru.updateScript = nix-update-script { };

  meta = with lib; {
    homepage = "https://codeberg.org/vula/highctidh";
    description = "high-ctidh fork as a portable shared library";
    maintainers = with maintainers; [ mightyiam ];
    license = licenses.publicDomain;
    platforms = [
      "x86_64-linux"
      "i686-linux"
      "aarch64-linux"
      "armv7l-linux"
      "loongarch64-linux"
      "mips-linux"
      "mipsel-linux"
      "mips64-linux"
      "mips64el-linux"
      "powerpc64-linux"
      "powerpc64le-linux"
      "riscv64-linux"
      "s390x-linux"
    ];
  };
})
