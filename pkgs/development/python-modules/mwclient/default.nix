{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  mock,
  pytest-cov-stub,
  pytestCheckHook,
  requests,
  requests-oauthlib,
  responses,
  six,
}:

buildPythonPackage rec {
  version = "0.11.0";
  pname = "mwclient";
  format = "setuptools";

  src = fetchFromGitHub {
    owner = "mwclient";
    repo = "mwclient";
    tag = "v${version}";
    sha256 = "sha256-qnWVQEG1Ri0z4RYmmG/fxYrlIFFf/6PnP5Dnv0cZb5I=";
  };

  propagatedBuildInputs = [
    requests
    requests-oauthlib
    six
  ];

  postPatch = ''
    substituteInPlace test/test_client.py \
      --replace-fail "import pkg_resources  # part of setuptools" "from importlib.metadata import version as distribution_version" \
      --replace-fail 'pkg_resources.require("mwclient")[0].version' 'distribution_version("mwclient")'
  '';

  nativeCheckInputs = [
    mock
    pytest-cov-stub
    pytestCheckHook
    responses
  ];

  pythonImportsCheck = [ "mwclient" ];

  meta = {
    description = "Python client library to the MediaWiki API";
    license = lib.licenses.mit;
    homepage = "https://github.com/mwclient/mwclient";
    maintainers = [ ];
  };
}
