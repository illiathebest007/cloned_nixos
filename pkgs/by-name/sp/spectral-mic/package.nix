{
  lib,
  rustPlatform,
  fetchFromGitea,
  pkg-config,
  clang,
  llvmPackages,
  makeWrapper,
  makeFontsConf,
  libxkbcommon,
  wayland,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  fontconfig,
  freetype,
  pipewire,
  jetbrains-mono,
  versionCheckHook,
}:
let
  runtimeLibs = [
    libxkbcommon
    wayland
    libx11
    libxcursor
    libxi
    libxrandr
    fontconfig
    freetype
    pipewire
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "spectral-mic";
  version = "0.5.0";

  __structuredAttrs = true;

  src = fetchFromGitea {
    domain = "codeberg.org";
    owner = "mmc";
    repo = "spectral";
    tag = "v${finalAttrs.version}";
    hash = "sha256-qtMEB3JpgIIGjtqymbalC3bUZZLfchrv/6iRlObBZSY=";
  };

  cargoHash = "sha256-PMq1fM13qx+jhrgTxNPOHd2EHKDx4BzhItYl01ovDJE=";

  nativeBuildInputs = [
    pkg-config
    clang
    makeWrapper
  ];

  buildInputs = runtimeLibs;

  env.LIBCLANG_PATH = "${llvmPackages.libclang.lib}/lib";

  postInstall = ''
    install -Dm644 assets/page.codeberg.mmc.Spectral.desktop $out/share/applications/page.codeberg.mmc.Spectral.desktop
    install -Dm644 assets/page.codeberg.mmc.Spectral.metainfo.xml $out/share/metainfo/page.codeberg.mmc.Spectral.metainfo.xml
    install -Dm644 assets/spectral.png $out/share/icons/hicolor/512x512/apps/page.codeberg.mmc.Spectral.png
    install -Dm644 THIRD-PARTY.md $out/share/licenses/spectral-mic/THIRD-PARTY.md

    wrapProgram $out/bin/spectral \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}" \
      --set FONTCONFIG_FILE "${makeFontsConf { fontDirectories = [ jetbrains-mono ]; }}"

    wrapProgram $out/bin/spectral-daemon \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}" \
      --prefix PATH : "${lib.makeBinPath [ pipewire ]}"
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  meta = {
    description = "Real-time audio noise suppression application";
    longDescription = ''
      Spectral is a real-time audio noise suppression application powered by
      RNNoise, a hybrid DSP and neural-network-based noise suppression system.
      It creates a virtual microphone that can be used with any application,
      filtering out background noise in real-time.
    '';
    homepage = "https://codeberg.org/mmc/spectral";
    license = lib.licenses.gpl3Only;
    maintainers = [ lib.maintainers.mmclinton ];
    mainProgram = "spectral";
    platforms = lib.platforms.linux;
  };
})
