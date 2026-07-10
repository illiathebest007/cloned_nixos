{
  lib,
  fetchFromGitHub,
  mkLibretroCore,
}:
mkLibretroCore {
  core = "stella";
  version = "0-unstable-2026-07-06";

  src = fetchFromGitHub {
    owner = "stella-emu";
    repo = "stella";
    rev = "fb2cd0e0cbd4b60ed45e7485ac7f2fdbcf30e8ce";
    hash = "sha256-C+N5ag4Up0Lpun14mCCxgrP4ICpDn+SlNJ31n9PVanE=";
  };

  makefile = "Makefile";
  preBuild = "cd src/os/libretro";
  dontConfigure = true;

  meta = {
    description = "Port of Stella to libretro";
    homepage = "https://github.com/stella-emu/stella";
    license = lib.licenses.gpl2Only;
  };
}
