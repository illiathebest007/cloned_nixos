{
  lib,
  stdenv,
  autoPatchelfHook,
  buildPythonPackage,
  fetchurl,
  absl-py,
  certifi,
  flatbuffers,
  matplotlib,
  numpy,
  opencv-contrib-python,
  sounddevice,
}:

buildPythonPackage {
  pname = "mediapipe";
  version = "0.10.35";
  format = "wheel";

  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/32/8f/1bc57dbc9b7b03c8f875aac23380ec57e9002cc02fe6720045fb263f3966/mediapipe-0.10.35-py3-none-manylinux_2_28_x86_64.whl";
    hash = "sha256-25pXnfSM/+lXDNPpP2pdLdCJoRA7hGxgxbXeiiHDjbA=";
  };

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    autoPatchelfHook
  ];

  dependencies = [
    absl-py
    certifi
    flatbuffers
    matplotlib
    numpy
    opencv-contrib-python
    sounddevice
  ];

  pythonImportsCheck = [ "mediapipe" ];

  meta = {
    description = "On-device machine learning pipelines";
    homepage = "https://github.com/google-ai-edge/mediapipe";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [ Tenshock ];
    platforms = [ "x86_64-linux" ];
  };
}
