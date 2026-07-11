{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
}:

buildPythonPackage (finalAttrs: {
  pname = "comfyui-workflow-templates-json";
  version = "0.1.1";
  pyproject = true;

  src = fetchPypi {
    pname = "comfyui_workflow_templates_json";
    inherit (finalAttrs) version;
    hash = "sha256-MokLvplTioWbjr9HyTA0bp4WSIAGmGtpwhYhfsXgwaQ=";
  };

  build-system = [ setuptools ];

  # Package only ships static workflow JSON assets; no tests.
  doCheck = false;

  pythonImportsCheck = [ "comfyui_workflow_templates_json" ];

  meta = {
    description = "Workflow template JSON definitions for ComfyUI";
    homepage = "https://github.com/Comfy-Org/workflow_templates";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ caniko ];
  };
})
