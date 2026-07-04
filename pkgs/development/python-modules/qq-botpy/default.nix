{
  aiohttp,
  apscheduler,
  buildPythonPackage,
  fetchFromGitHub,
  lib,
  pyyaml,
  setuptools,
}:

buildPythonPackage rec {
  pname = "qq-botpy";
  version = "1.2.1";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "tencent-connect";
    repo = "botpy";
    tag = "v${version}";
    hash = "sha256-+wc8yY/wY1Vlar+GH4U2Tjmb6sO5XdRJLERrsICJ4jc=";
  };

  build-system = [ setuptools ];

  dependencies = [
    aiohttp
    apscheduler
    pyyaml
  ];

  pythonImportsCheck = [ "botpy" ];

  meta = {
    description = "QQ robot client based on the QQ Bot open platform API";
    homepage = "https://github.com/tencent-connect/botpy";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ gdifolco ];
  };
}
