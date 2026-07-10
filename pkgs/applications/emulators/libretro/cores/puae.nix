{
  lib,
  fetchFromGitHub,
  mkLibretroCore,
}:
mkLibretroCore {
  core = "puae";
  version = "0-unstable-2026-07-10";

  src = fetchFromGitHub {
    owner = "libretro";
    repo = "libretro-uae";
    rev = "4c518532b15818aa32f89268c832ccb2c4867bcd";
    hash = "sha256-FKUgeMk1H1P98OiHXSBuvKOlykDrIzZijzCLIl4o2MU=";
  };

  makefile = "Makefile";

  meta = {
    description = "Amiga emulator based on WinUAE";
    homepage = "https://github.com/libretro/libretro-uae";
    license = lib.licenses.gpl2Only;
  };
}
