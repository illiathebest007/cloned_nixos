{
  lib,
  buildPythonPackage,
  flet-client-flutter,

  # build-system
  setuptools,

  # dependencies
  httpx,
  msgpack,
  oauthlib,
  repath,

  # tests
  pytest-asyncio,
  pytestCheckHook,
}:

buildPythonPackage rec {
  pname = "flet";
  inherit (flet-client-flutter) version src;
  pyproject = true;

  sourceRoot = "${src.name}/sdk/python/packages/flet";

  build-system = [ setuptools ];

  dependencies = [
    httpx
    msgpack
    oauthlib
    repath
  ];

  postPatch = ''
        # Pin versions set by CI for release builds.
        substituteInPlace src/flet/version.py \
          --replace-fail 'flet_version = ""' 'flet_version = "${version}"' \
          --replace-fail 'flutter_version = ""' 'flutter_version = "3.41.7"'

        # Do not attempt pip/uv installs of companion packages under Nix.
        cat >> src/flet/utils/pip.py <<'PIP'

    def install_flet_package(name: str):
        import warnings

        warnings.warn(
            f'install_flet_package({name!r}) is disabled in the nixpkgs build; '
            f'install python3Packages."{name}" instead',
            stacklevel=2,
        )
    PIP
  '';

  nativeCheckInputs = [
    pytest-asyncio
    pytestCheckHook
  ];

  # Unit tests only; integration_tests need the full monorepo + examples tree.
  enabledTestPaths = [ "tests" ];

  pythonImportsCheck = [ "flet" ];

  meta = {
    description = "Framework that enables you to easily build realtime web, mobile, and desktop apps in Python";
    homepage = "https://flet.dev/";
    changelog = "https://github.com/flet-dev/flet/releases/tag/v${version}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [
      heyimnova
    ];
    mainProgram = "flet";
  };
}
