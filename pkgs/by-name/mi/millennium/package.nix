{
  cmake,
  ninja,
  pkg-config,
  bun,
  nodejs,
  patchelf,
  fetchFromGitHub,
  nix-update-script,
  writableTmpDirAsHomeHook,

  lib,
  stdenvNoCC,
  stdenv,
  pkgsi686Linux,
  libx11,
  libxi,
  libxtst,
  re2,

}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "millennium";
  version = "3.3.1";

  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "SteamClientHomebrew";
    repo = "Millennium";
    tag = "v${finalAttrs.version}";
    hash = "sha256-nqNRtEkYgXawzpw/xCAgMSyaHKl5GFvzKm8WOoaUN24=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
  ];

  cmakeFlags = [
    (lib.cmakeBool "DISTRO_NIX" true)
    (lib.cmakeBool "MILLENNIUM_BUILD_TESTS" false)
  ];

  typescript-deps = stdenvNoCC.mkDerivation {
    pname = "millennium-typescript-deps";
    inherit (finalAttrs) src version;

    sourceRoot = "${finalAttrs.src.name}/src/typescript";

    nativeBuildInputs = [
      writableTmpDirAsHomeHook
      bun
    ];

    buildPhase = ''
      bun install --frozen-lockfile
    '';

    installPhase = ''
      mkdir -p $out
      for dir in "./." "ttc" "sdk/packages/client" "sdk/packages/browser" "sdk/packages/loader" "frontend"; do
        if [ -d "$dir" ]; then
          mkdir -p "$out/src/typescript/$dir"
          cp -r "$dir/node_modules" "$out/src/typescript/$dir/node_modules"
        fi
      done
    '';

    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-07kSANQ5uLwsLX+wuS0Cq2YSeTqkSVnUBGqadP0Uj4Y=";
  };

  millennium-32-bit-libs = pkgsi686Linux.stdenv.mkDerivation {
    pname = "millennium-32-bit";
    inherit (finalAttrs) src version cmakeFlags;

    nativeBuildInputs = finalAttrs.nativeBuildInputs ++ [
      bun
      nodejs
      patchelf
    ];

    buildInputs = [
      pkgsi686Linux.libx11
      pkgsi686Linux.libxi
      pkgsi686Linux.libxtst
      pkgsi686Linux.openssl
      pkgsi686Linux.curl
      pkgsi686Linux.minizip-ng
      pkgsi686Linux.bzip2
      pkgsi686Linux.xz
      pkgsi686Linux.zstd
      pkgsi686Linux.nlohmann_json
      pkgsi686Linux.zlib
      pkgsi686Linux.luajit
    ];

    postPatch = ''
      cp -r ${finalAttrs.typescript-deps}/src .
      patchShebangs src/typescript/node_modules
      for dir in "ttc/" "sdk/packages/client/" "sdk/packages/browser/" "sdk/packages/loader/" "frontend/"; do
        if [ -d "src/typescript/$dir" ]; then

          (cd "src/typescript/$dir" && bun run build)
        fi
      done
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib/
      install -Dm755 libmillennium_x86.so           $out/lib/libmillennium_x86.so
      install -Dm755 libmillennium_luavm_x86        $out/lib/libmillennium_luavm_x86
      install -Dm755 libmillennium_bootstrap_x86.so $out/lib/libmillennium_bootstrap_x86.so
      runHook postInstall
    '';

  };

  millennium-64-bit-libs = stdenv.mkDerivation {
    pname = "millennium-64-bit";
    inherit (finalAttrs) src version nativeBuildInputs;

    buildInputs = [
      libx11
      libxi
      libxtst
      re2
    ];

    cmakeFlags = finalAttrs.cmakeFlags ++ [
      (lib.cmakeBool "MILLENNIUM_NIX_64BIT" true)
    ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib/
      install -Dm755 libmillennium_hhx64.so           $out/lib/libmillennium_hhx64.so
      install -Dm755 libmillennium_pvs64              $out/lib/libmillennium_pvs64
      install -Dm755 libmillennium_bootstrap_hhx64.so $out/lib/libmillennium_bootstrap_hhx64.so
      runHook postInstall
    '';
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib
    cp -r ${finalAttrs.millennium-32-bit-libs}/lib/* $out/lib/
    cp -r ${finalAttrs.millennium-64-bit-libs}/lib/* $out/lib/
    runHook postInstall
  '';

  postFixup = ''
    patchelf --force-rpath --set-rpath \
      "$(patchelf --print-rpath $out/lib/libmillennium_x86.so)" $out/lib/libmillennium_x86.so
    patchelf --force-rpath --set-rpath \
      "$(patchelf --print-rpath $out/lib/libmillennium_bootstrap_x86.so)" $out/lib/libmillennium_bootstrap_x86.so
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--subpackage=typescript-deps"
    ];
  };

  meta = {
    homepage = "https://github.com/SteamClientHomebrew/Millennium";
    license = lib.licenses.mit;
    description = "Modding framework to create, manage and use themes/plugins for Steam";
    longDescription = "An open-source low-code modding framework to create, manage and use themes/plugins for the desktop Steam Client without any low-level internal interaction or overhead";

    maintainers = [ lib.maintainers.DrymarchonShaun ];
    platforms = [ "x86_64-linux" ];
  };

})
