{
  writeText,
  river,
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  wayland,
  libxkbcommon,
  freetype,
  fontconfig,
}:

let
  description = "Stacking window manager for the River Wayland compositor, written in Rust";
  mainProgram = "canoe";

  sessionFile = writeText "canoe.desktop" ''
    [Desktop Entry]
    Name=Canoe 🛶
    Comment=${description}
    Exec=${lib.getExe river} -c ${mainProgram}
    Type=Application
  '';

in
rustPlatform.buildRustPackage rec {
  pname = "canoe";
  version = "0.5.1";

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "roblillack";
    repo = "canoe";
    rev = "v${version}";
    hash = "sha256-oHaoeLQhj0L+1URXIrgfuFkAScXVVWqDiGdxq14zUqI=";
  };

  nativeBuildInputs = [
    pkg-config
  ];
  buildInputs = [
    wayland
    libxkbcommon
    freetype
    fontconfig
  ];

  cargoHash = "sha256-qMzqyZ6dSyIYhsXBjvtSiX4pptKP+6G3fze8NSPeza4=";

  postInstall = ''
    mkdir -p $out/share/wayland-sessions
    install ${sessionFile} $out/share/wayland-sessions/canoe.desktop
  '';

  meta = {
    inherit description mainProgram;
    homepage = "https://github.com/roblillack/canoe";
    license = with lib.licenses; [ mit ];
    maintainers = with lib.maintainers; [ astro ];
  };
}
