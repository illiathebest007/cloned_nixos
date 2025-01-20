{
  stdenv,
  lib,
  fetchFromGitLab,
  desktop-file-utils,
  libadwaita,
  meson,
  ninja,
  pkg-config,
  wrapGAppsHook4,
  webkitgtk_6_0,
  blueprint-compiler,
  evolution-data-server-gtk4,
  gst_all_1,
  libportal-gtk4,
  libpsl,
  fetchpatch,
}:

stdenv.mkDerivation {
  pname = "stamp";
  version = "0-unstable-2026-07-03";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitLab {
    domain = "gitlab.gnome.org";
    owner = "jbrummer";
    repo = "stamp";
    rev = "8943fe4588f83dc101351feb0269441b8fb0b4e4";
    hash = "sha256-s4c8ev25SQgOeZvpI+kjf5oPCcJkYDGssVT8ZjVfVkk=";
  };

  # Add missing dependency, see
  # https://gitlab.gnome.org/jbrummer/stamp/-/merge_requests/166
  patches = [
    (fetchpatch {
      url = "https://gitlab.gnome.org/jbrummer/stamp/-/commit/0c93d69cc6f96e1b097146463682283360a927c4.patch";
      hash = "sha256-dhUUg4lAxxODNU9SL6SUPNqgIBHqF2hjWuZ+h++YEF8=";
      name = "add_missing_gio_dep.patch";
    })
  ];

  dontUseCmakeConfigure = true;

  nativeBuildInputs = [
    blueprint-compiler
    desktop-file-utils
    meson
    ninja
    pkg-config
    wrapGAppsHook4
  ];

  buildInputs = [
    evolution-data-server-gtk4
    gst_all_1.gstreamer
    libadwaita
    libportal-gtk4
    libpsl
    webkitgtk_6_0
  ];

  meta = {
    description = "Modern GTK4 email client for the GNOME ecosystem";
    homepage = "https://gitlab.gnome.org/jbrummer/stamp";
    maintainers = with lib.maintainers; [ onny ];
    license = with lib.licenses; [ gpl3Plus ];
    platforms = lib.platforms.linux;
    mainProgram = "stamp";
  };
}
