{
  lib,
  fetchpatch,
  fetchPypi,
  buildPythonPackage,
  python,

  # dependencies
  absl-py,
  grpcio,
  markdown,
  numpy,
  packaging,
  pillow,
  protobuf,
  setuptools,
  tensorboard-data-server,
  werkzeug,

  # tests
  versionCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "tensorboard";
  version = "2.21.0";
  format = "wheel";
  __structuredAttrs = true;

  # tensorflow/tensorboard is built from a downloaded wheel, because
  # https://github.com/tensorflow/tensorboard/issues/719 blocks buildBazelPackage.
  src = fetchPypi {
    inherit (finalAttrs) pname version;
    format = "wheel";
    dist = "py3";
    python = "py3";
    hash = "sha256-cnkxbctr1bw5HWI96oQVMSmc3hiHMQ6BM7w0qZbTIlU=";
  };

  dependencies = [
    absl-py
    grpcio
    markdown
    numpy
    packaging
    pillow
    protobuf
    setuptools
    tensorboard-data-server
    werkzeug
  ];

  postInstall =
    let
      patch = fetchpatch {
        name = "remove-runtime-pkg_resources-dependency.patch";
        url = "https://github.com/tensorflow/tensorboard/commit/29f809f4737489912612635d9079a61f8e570bb8.patch";
        excludes = [
          "tensorboard/BUILD"
          "tensorboard/data/BUILD"
          "tensorboard/default_test.py"
          "tensorboard/version_test.py"
        ];
        hash = "sha256-+jaXI4fVQP4mOg6y94KPMMCg3XuHV/gBUDNsp3ogS6c=";
      };
    in
    ''
      pushd $out/${python.sitePackages}
      patch -p1 < ${patch}
      popd
    '';

  pythonImportsCheck = [
    "tensorboard"
    "tensorboard.backend"
    "tensorboard.compat"
    "tensorboard.data"
    "tensorboard.plugins"
    "tensorboard.summary"
    "tensorboard.util"
  ];

  nativeCheckInputs = [
    versionCheckHook
  ];

  meta = {
    description = "TensorFlow's Visualization Toolkit";
    homepage = "https://www.tensorflow.org/";
    downloadPage = "https://github.com/tensorflow/tensorboard";
    changelog = "https://github.com/tensorflow/tensorboard/blob/${finalAttrs.version}/RELEASE.md";
    license = lib.licenses.asl20;
    mainProgram = "tensorboard";
    maintainers = with lib.maintainers; [
      GaetanLepage
    ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
})
