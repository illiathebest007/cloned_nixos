{
  lib,
  buildPythonPackage,
  fetchPypi,
  setuptools,
}:

buildPythonPackage (finalAttrs: {
  pname = "comfyui-frontend-package";
  version = "1.45.20";
  pyproject = true;

  src = fetchPypi {
    pname = "comfyui_frontend_package";
    inherit (finalAttrs) version;
    hash = "sha256-UXQij5du9DzEOraXlCS3AJrfSZBuV5UZnZGQh1+gmB4=";
  };

  build-system = [ setuptools ];

  env = {
    COMFYUI_FRONTEND_VERSION = finalAttrs.version;
  };

  # Package only ships the prebuilt frontend bundle; no tests.
  doCheck = false;

  pythonImportsCheck = [ "comfyui_frontend_package" ];

  meta = {
    description = "Frontend assets for ComfyUI";
    homepage = "https://github.com/Comfy-Org/ComfyUI_frontend";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ caniko ];
    # The frontend is fetched as a prebuilt PyPI sdist. Building from source
    # is tracked as a follow-up (see nixpkgs#441841).
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
