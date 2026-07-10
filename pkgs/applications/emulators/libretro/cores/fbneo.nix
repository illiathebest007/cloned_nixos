{
  lib,
  fetchFromGitHub,
  mkLibretroCore,
}:
mkLibretroCore {
  core = "fbneo";
  version = "0-unstable-2026-07-09";

  src = fetchFromGitHub {
    owner = "libretro";
    repo = "fbneo";
    rev = "eb4a2b47277c11ba6cb22b496264306cba240101";
    hash = "sha256-/bIC12bja709ACxzX0UZEARNKBX5XsBOtRFvJ33AYpE=";
  };

  makefile = "Makefile";
  preBuild = "cd src/burner/libretro";

  meta = {
    description = "Port of FBNeo to libretro";
    homepage = "https://github.com/libretro/fbneo";
    license = lib.licenses.unfreeRedistributable;
  };
}
