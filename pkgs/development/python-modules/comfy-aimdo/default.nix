{
  lib,
  buildPythonPackage,
  cmake,
  fetchFromGitHub,
  setuptools,
  setuptools-scm,
}:

let
  funchookVersion = "1.1.3";
  funchook = fetchFromGitHub {
    owner = "kubo";
    repo = "funchook";
    tag = "v${funchookVersion}";
    fetchSubmodules = true;
    hash = "sha256-u/RXMNyKL6L7p5gEFnAQTErPXXGKXv74jbYlBbG0Wy4=";
  };
in
buildPythonPackage (finalAttrs: {
  pname = "comfy-aimdo";
  version = "0.4.10";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "Comfy-Org";
    repo = "comfy-aimdo";
    tag = "v${finalAttrs.version}";
    hash = "sha256-57z8NrEabc0RrTJavbdbpOZSLkNarPA2D+hZ+WUS4r4=";
  };

  postPatch = ''
    mkdir build
    cp -r ${funchook} build/funchook-${funchookVersion}
    chmod -R +w build

    chmod +x scripts/*.sh
    patchShebangs scripts/*.sh
  '';

  nativeBuildInputs = [
    cmake
  ];

  dontUseCmakeConfigure = true;

  build-system = [
    setuptools
    setuptools-scm
  ];

  preBuild = ''
    ./scripts/build-linux-aimdo.sh
  '';

  # Upstream ships no test suite at this tag.
  doCheck = false;

  pythonImportsCheck = [ "comfy_aimdo" ];

  meta = {
    description = "AI model dynamic offloader for ComfyUI";
    homepage = "https://github.com/Comfy-Org/comfy-aimdo";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ caniko ];
  };
})
