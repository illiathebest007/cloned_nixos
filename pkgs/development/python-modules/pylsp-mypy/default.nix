{
  lib,
  buildPythonPackage,
  fetchPypi,

  # build-system
  setuptools,

  # dependencies
  mypy,
  pytestCheckHook,
  python-lsp-server,
}:

buildPythonPackage (finalAttrs: {
  pname = "pylsp-mypy";
  version = "0.7.3";
  pyproject = true;

  src = fetchPypi {
    pname = "pylsp_mypy";
    inherit (finalAttrs) version;
    hash = "sha256-en0xF+oDYcri7QBhQZXTb0wVegYRbIeSRJ4Z9XMZ3b8=";
  };

  build-system = [ setuptools ];

  dependencies = [
    mypy
    python-lsp-server
  ];

  nativeCheckInputs = [ pytestCheckHook ];

  pythonImportsCheck = [ "pylsp_mypy" ];

  disabledTests = [
    # Tests wants to call dmypy
    "test_option_overrides_dmypy"
  ];

  meta = {
    description = "Mypy plugin for the Python LSP Server";
    homepage = "https://pypi.org/project/pylsp-mypy/";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ cpcloud ];
  };
})
