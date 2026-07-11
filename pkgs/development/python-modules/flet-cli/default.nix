{
  lib,
  buildPythonPackage,
  flet-client-flutter,

  # build-system
  setuptools,

  binaryornot,
  chardet,
  cookiecutter,
  flet,
  flet-desktop,
  flet-web,
  packaging,
  qrcode,
  watchdog,
}:

buildPythonPackage rec {
  pname = "flet-cli";
  inherit (flet-client-flutter) version src;
  pyproject = true;

  sourceRoot = "${src.name}/sdk/python/packages/flet-cli";

  build-system = [ setuptools ];

  dependencies = [
    binaryornot
    chardet
    cookiecutter
    flet
    flet-desktop
    flet-web
    packaging
    qrcode
    watchdog
  ];

  pythonRelaxDeps = [
    "binaryornot"
    "chardet"
    "qrcode"
    "watchdog"
  ];

  postPatch = ''
    substituteInPlace src/flet_cli/version.py \
      --replace-fail 'version = ""' 'version = "${version}"'
  '';

  makeWrapperArgs = [
    "--prefix"
    "PYTHONPATH"
    ":"
    "$PYTHONPATH"
  ];

  postInstall = ''
    mkdir -p $out/bin
    makeWrapper ${flet}/bin/flet $out/bin/flet \
      --prefix PYTHONPATH : $PYTHONPATH
  '';

  pythonImportsCheck = [ "flet_cli" ];

  meta = {
    description = "Command-line interface tool for Flet, a framework for building interactive multi-platform applications using Python";
    homepage = "https://flet.dev/";
    changelog = "https://github.com/flet-dev/flet/releases/tag/v${version}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [
      heyimnova
    ];
    mainProgram = "flet";
  };
}
