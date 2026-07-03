{
  lib,
  stdenv,
  autoPatchelfHook,
  buildPythonPackage,
  fetchurl,
  audiolab,
  click,
  matplotlib,
  numpy,
  tqdm,
}:

let
  pname = "pyrnnoise";
  version = "0.4.3";

  srcs = {
    x86_64-linux = fetchurl {
      url = "https://files.pythonhosted.org/packages/04/51/993a25a8b5220e23e0a31ff98747b8fce4685336e0fc4e8e156feab5c4f1/pyrnnoise-0.4.3-py3-none-manylinux1_x86_64.whl";
      hash = "sha256-GwlHd+c3l8XdZHeCkCxpHruaPEVsh450JZf1tVU1o9s=";
    };
    aarch64-linux = fetchurl {
      url = "https://files.pythonhosted.org/packages/aa/e4/9a13ede6521360341314bf90d5b687cd3f1bd4259bfea740dbc88340484a/pyrnnoise-0.4.3-py3-none-manylinux2014_aarch64.whl";
      hash = "sha256-FhxX4FJX4LUfGyFnXcst67jMhpA8H+LMw/60Mi5UVzI=";
    };
  };
in
buildPythonPackage {
  inherit pname version;
  format = "wheel";

  src =
    srcs.${stdenv.hostPlatform.system}
      or (throw "pyrnnoise is not available on ${stdenv.hostPlatform.system}");

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    autoPatchelfHook
  ];

  dependencies = [
    audiolab
    click
    matplotlib
    numpy
    tqdm
  ];

  pythonImportsCheck = [ "pyrnnoise" ];

  meta = {
    description = "Python bindings for RNNoise";
    homepage = "https://github.com/pengzhendong/pyrnnoise";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [ Tenshock ];
    platforms = builtins.attrNames srcs;
  };
}
