{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  makeWrapper,
  alsa-lib,
  ffmpeg,
  fontconfig,
  freetype,
  libdrm,
  libGL,
  libx11,
  libxcb,
  libxkbcommon,
  wayland,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "frame-media-converter";
  version = "0.31.0";

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "66HEX";
    repo = "frame";
    tag = finalAttrs.version;
    hash = "sha256-nf0fQUeU/J7dsK7TYgCTKG1f21XJMQYbwibBm8lIhoo=";
  };

  cargoHash = "sha256-DxHQvtS8Z19F9RSnCwUw177iu+VRW0RbHotDT/SW2GE=";
  cargoBuildFlags = [
    "--package"
    "frame-app"
  ];
  cargoTestFlags = [
    "--package"
    "frame-app"
  ];

  nativeBuildInputs = [
    makeWrapper
    pkg-config
  ];

  buildInputs = [
    alsa-lib
    fontconfig
    freetype
    libdrm
    libGL
    libx11
    libxcb
    libxkbcommon
    wayland
  ];

  postInstall = ''
    install -Dm444 frame-app/resources/frame.desktop.in \
      $out/share/applications/frame.desktop
    substituteInPlace $out/share/applications/frame.desktop \
      --replace-fail '$APP_NAME' Frame \
      --replace-fail '$APP_CLI' frame \
      --replace-fail '$APP_ICON' frame

    install -Dm444 frame-app/resources/app-icons/32x32.png \
      $out/share/icons/hicolor/32x32/apps/frame.png
    install -Dm444 frame-app/resources/app-icons/64x64.png \
      $out/share/icons/hicolor/64x64/apps/frame.png
    install -Dm444 frame-app/resources/app-icons/128x128.png \
      $out/share/icons/hicolor/128x128/apps/frame.png
    install -Dm444 frame-app/resources/app-icons/128x128@2x.png \
      $out/share/icons/hicolor/256x256/apps/frame.png
    install -Dm444 frame-app/resources/app-icons/icon.png \
      $out/share/icons/hicolor/512x512/apps/frame.png
  '';

  postFixup = ''
    wrapProgram $out/bin/frame \
      --prefix PATH : ${lib.makeBinPath [ ffmpeg ]} \
      --set FRAME_USE_SYSTEM_MEDIA_TOOLS 1 \
      --set FRAME_UPDATE_EXPLANATION \
        'This Nixpkgs build is managed by Nix. Install updates through your Nix profile, flake, or NixOS configuration.'
  '';

  meta = {
    description = "Native desktop interface for FFmpeg media conversion";
    homepage = "https://github.com/66HEX/frame";
    changelog = "https://github.com/66HEX/frame/blob/${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.gpl3Plus;
    mainProgram = "frame";
    maintainers = [ lib.maintainers._66HEX ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
