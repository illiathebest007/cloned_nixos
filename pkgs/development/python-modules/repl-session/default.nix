{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
  argh,
  msgspec,
  pexpect,
  nix-update-script,
}:

buildPythonPackage (finalAttrs: {
  pname = "repl-session";
  version = "0.2.0";
  pyproject = true;
  __structuredAttrs = true;

  src = fetchPypi {
    pname = "repl_session";
    inherit (finalAttrs) version;
    hash = "sha256-R4Bh1+UKaR8EoAKul3bERGgLeBo+N9QDqcVvF3+gH6E=";
  };

  build-system = [ setuptools ];

  dependencies = [
    argh
    msgspec
    pexpect
  ];

  pythonImportsCheck = [
    "repl_session"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Runs a session with a Read-Eval-Print-Loop (REPL)";
    homepage = "https://pypi.org/project/repl-session";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ mjm ];
  };
})
