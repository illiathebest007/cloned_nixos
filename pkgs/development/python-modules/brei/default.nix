{
  lib,
  buildPythonPackage,
  fetchPypi,
  poetry-core,
  argh,
  rich,
  rich-argparse,
  nix-update-script,
}:

buildPythonPackage (finalAttrs: {
  pname = "brei";
  version = "0.2.4";
  pyproject = true;
  __structuredAttrs = true;

  src = fetchPypi {
    inherit (finalAttrs) pname version;
    hash = "sha256-+4ofGRoccKganfNmxTDgGTi4CC5xmOiY1OqOtTBm+pI=";
  };

  build-system = [ poetry-core ];

  dependencies = [
    argh
    rich
    rich-argparse
  ];

  pythonRelaxDeps = [
    "argh"
    "rich"
  ];

  pythonImportsCheck = [
    "brei"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "A minimal build system";
    homepage = "https://pypi.org/project/brei";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ mjm ];
  };
})
