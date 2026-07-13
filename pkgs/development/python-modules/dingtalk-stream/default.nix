{
  aiohttp,
  buildPythonPackage,
  fetchFromGitHub,
  lib,
  requests,
  setuptools,
  websockets,
}:

buildPythonPackage rec {
  pname = "dingtalk-stream";
  version = "0.24.3";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "open-dingtalk";
    repo = "dingtalk-stream-sdk-python";
    tag = "v${version}";
    hash = "sha256-ShJwTb+ObaewGGki9pdW7VYOBK6CBXhcsTiBj/5N0kM=";
  };

  build-system = [ setuptools ];

  dependencies = [
    aiohttp
    requests
    websockets
  ];

  pythonImportsCheck = [ "dingtalk_stream" ];

  meta = {
    description = "Python SDK for the DingTalk stream mode chatbot";
    homepage = "https://github.com/open-dingtalk/dingtalk-stream-sdk-python";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ gdifolco ];
  };
}
