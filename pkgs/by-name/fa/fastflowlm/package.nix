{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  patchelf,
  boost,
  curl,
  cargo,
  ffmpeg,
  openxr-loader,
  libuuid,
  libdrm,
  fftw,
  fftwFloat,
  fftwLongDouble,
  tokenizers-cpp,
  xrt,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "fastflowlm";
  version = "0.9.37";
  
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "FastFlowLM";
    repo = "FastFlowLM";
    tag = "v${finalAttrs.version}";
    hash = "sha256-OXIcpvajEVdetp/I6tWI7swD36gsMBqc5oSbd9cfztU=";
  };

  sourceRoot = "${finalAttrs.src.name}/src";

  patches = [
    ./use-external-tokenizers.patch
  ];

  # Disable symlink creation that tries to write to /usr/local/bin
  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail "if(NOT WIN32 AND NOT CMAKE_INSTALL_PREFIX" "if(FALSE AND NOT CMAKE_INSTALL_PREFIX"
  '';

  nativeBuildInputs = [
    cargo
    cmake
    ninja
    patchelf
    pkg-config
  ];

  buildInputs = [
    boost
    curl
    ffmpeg
    fftw
    fftwFloat
    fftwLongDouble
    libdrm
    libuuid
    openxr-loader
    tokenizers-cpp
    tokenizers-cpp.tokenizers-c
    xrt.xdna
  ];

  cmakeFlags = [
    (lib.cmakeFeature "TOKENIZERS_CPP_LIB_PATH" "${lib.getLib tokenizers-cpp}/lib/libtokenizers_cpp.a")
    (lib.cmakeFeature "TOKENIZERS_CPP_INCLUDE_PATH" "${lib.getDev tokenizers-cpp}/include")
    (lib.cmakeFeature "TOKENIZERS_C_LIB_PATH" "${lib.getLib tokenizers-cpp.tokenizers-c}/lib/libtokenizers_c.a")
    (lib.cmakeFeature "FLM_VERSION" finalAttrs.version)
    (lib.cmakeFeature "NPU_VERSION" finalAttrs.version)
    (lib.cmakeFeature "XRT_INCLUDE_DIR" "${lib.getDev xrt.xdna}/include")
    (lib.cmakeFeature "XRT_LIB_DIR" "${lib.getLib xrt.xdna}/lib")
  ];

  env.NIX_LDFLAGS = toString [
    "-L${lib.getLib tokenizers-cpp.tokenizers-c}/lib"
    "-ltokenizers_c"
  ];

  postFixup = ''
    # Patch RPATH of prebuilt shared libraries to include libgomp and XRT
    for lib in $out/lib/*.so; do
      patchelf --add-rpath ${stdenv.cc.cc.lib}/lib:${xrt.xdna}/lib "$lib" || true
    done
    # Create symlink for xclbins that flm expects in bin/
    ln -sf ../share/flm/xclbins $out/bin/xclbins
  '';

  meta = {
    description = "High-performance LLM inference engine for AMD Ryzen AI NPUs";
    homepage = "https://fastflowlm.com";
    license = with lib.licenses; [
      mit
      unfree
    ];
    maintainers = with lib.maintainers; [ JohnMolotov ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "flm";
    sourceProvenance = with lib.sourceTypes; [
      fromSource
      binaryNativeCode
    ];
  };
})
