{
  lib,
  nix-update-script,
  stdenv,
  fetchFromGitHub,
  apple-sdk,
  cmake,
  coreutils,
  libxml2,
  lto ? true,
  openssl,
  pcre2,
  pony-corral,
  python3,
  zlib,
  ##  # Not really used for anything real, just at build time.
  git,
  replaceVars,
  which,
  z3,
  cctools,
  procps,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "ponyc";
  version = "0.67.0";

  src = fetchFromGitHub {
    owner = "ponylang";
    repo = "ponyc";
    tag = finalAttrs.version;
    hash = "sha256-9X2xaQ5nCV/sTL3WjXNDswIfNhlwgfV4/X70p1zTd2U=";
    fetchSubmodules = true;
  };

  benchmarkRev = "1.9.5";
  benchmark = fetchFromGitHub {
    owner = "google";
    repo = "benchmark";
    rev = "v${finalAttrs.benchmarkRev}";
    hash = "sha256-Mm4pG7zMB00iof32CxreoNBFnduPZTMp3reHMCIAFPQ=";
  };

  googletestRev = "1.17.0";
  googletest = fetchFromGitHub {
    owner = "google";
    repo = "googletest";
    rev = "v${finalAttrs.googletestRev}";
    hash = "sha256-HIHMxAUR4bjmFLoltJeIAVSulVQ6kVuIT2Ku+lwAx/4=";
  };

  nativeBuildInputs = [
    cmake
    which
    python3
    git
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    cctools.libtool
  ];

  buildInputs = [
    libxml2
    z3
    zlib
  ];

  patches = [
    ./cmake-presets.patch
    ./genexe-pony-linker.patch
    ./gencshim-pony-cc.patch
    # Sandbox disallows network access, so disabling problematic networking tests
    ./disable-networking-tests.patch
    ##  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    ##    (replaceVars ./fix-darwin-build.patch {
    ##      inherit apple-sdk;
    ##    })
  ];

  postUnpack = ''
    mkdir -p $NIX_BUILD_TOP/deps
    tar -C "$benchmark" -cf $NIX_BUILD_TOP/deps/benchmark-$benchmarkRev.tar .
    tar -C "$googletest" -cf $NIX_BUILD_TOP/deps/googletest-$googletestRev.tar .
  '';

  dontConfigure = true;

  postPatch = ''
    substituteInPlace packages/process/_test.pony \
        --replace-fail '"/bin/' '"${coreutils}/bin/' \
        --replace-fail '=/bin' "${coreutils}/bin"
    substituteInPlace src/libponyc/pkg/package.c \
        --replace-fail "/usr/local/lib" "" \
        --replace-fail "/opt/local/lib" ""

    # Replace downloads with local copies.
    substituteInPlace lib/CMakeLists.txt \
        --replace-fail "https://github.com/google/benchmark/archive/v$benchmarkRev.tar.gz" "$NIX_BUILD_TOP/deps/benchmark-$benchmarkRev.tar" \
        --replace-fail "https://github.com/google/googletest/releases/download/v$googletestRev/googletest-$googletestRev.tar.gz" "$NIX_BUILD_TOP/deps/googletest-$googletestRev.tar"
  '';

  # We do not concern ourselves with darwin as the ponyc compiler
  # has logic which overrides this environmental variable in this
  # case.
  env.arch =
    if stdenv.hostPlatform.isx86_64 then
      "x86-64"
    else if stdenv.hostPlatform.isAarch64 then
      "armv8-a"
    else
      lib.warn ''
        architecture '${stdenv.hostPlatform.system}' compiles with native optimizations,
        this may result in crashes on incompatible CPUs!
      '' "native";

  preBuild = ''
    extraFlags=(build_flags=-j$NIX_BUILD_CORES)
  ''
  + lib.optionalString stdenv.hostPlatform.isLinux ''
    libcDir=$(dirname "$($CC -print-file-name=crt1.o)")
    gccDir=$(dirname "$($CC -print-libgcc-file-name)")
    gccSharedDir=$(dirname "$($CC -print-file-name=libgcc_s.so)")
    dynamicLinker=$(cat "$NIX_CC/nix-support/dynamic-linker")
    libcIncDir="$(cat "$NIX_CC/nix-support/orig-libc-dev")/include"
    export NIX_CFLAGS_COMPILE="$NIX_CFLAGS_COMPILE -DPONY_NIX_LINK_LIBDIRS=\"$libcDir:$gccDir:$gccSharedDir\" -DPONY_NIX_DYNAMIC_LINKER=\"$dynamicLinker\" -DPONY_NIX_INCLUDE_DIRS=\"$libcIncDir:$gccDir/include:$gccDir/include-fixed\""
  ''
  ##  + lib.optionalString stdenv.hostPlatform.isAarch64 ''
  ##    # See this relnote about building on Raspbian:
  ##    # https://github.com/ponylang/ponyc/blob/0.46.0/.release-notes/0.45.2.md	/* should be taken care of by cmake */
  ##    extraFlags+=(pic_flag=-fPIC)
  ##  ''
  + ''
    cmake -DJOBS=$NIX_BUILD_CORES -P lib/build-libs.cmake
    cmake --preset release
    cmake --build --preset release
  '';

  enableParallelBuilding = true;

  env.NIX_CFLAGS_COMPILE = toString [
    "-Wno-error=redundant-move"
    "-Wno-error=implicit-fallthrough"
  ];

  doCheck = true;

  ##  enableParallelChecking = true;

  nativeCheckInputs = [ procps ];

  checkPhase = ''
    ctest --preset release -L ci-core
  '';

  installPhase = ''
    cmake --install build/build_release --prefix=$out
  '';

  dontStrip = true;

  passthru = {
    tests.pony-corral = pony-corral;
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Pony is an Object-oriented, actor-model, capabilities-secure, high performance programming language";
    homepage = "https://www.ponylang.io";
    license = lib.licenses.bsd2;
    maintainers = with lib.maintainers; [
      kamilchm
      redvers
      numinit
    ];
    platforms = [
      "x86_64-linux"
      "x86_64-darwin"
      "aarch64-linux"
      "aarch64-darwin"
    ];
  };
})
