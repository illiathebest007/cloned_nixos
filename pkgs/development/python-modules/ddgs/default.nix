{
  buildPythonPackage,
  click,
  fake-useragent,
  fastapi,
  fetchFromGitHub,
  httpx,
  lib,
  lxml,
  mcp,
  primp,
  setuptools,
  trio,
  uvicorn,
  versionCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "ddgs";
  version = "9.14.4";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "deedy5";
    repo = "ddgs";
    tag = "v${finalAttrs.version}";
    hash = "sha256-iKDdNt26Rpm6ogcvvy+tSCj4Ra7m3Jc2EhjQcFyVSvM=";
  };

  build-system = [ setuptools ];

  dependencies = [
    click
    fake-useragent
    httpx
    lxml
    primp
  ]
  ++ httpx.optional-dependencies.http2
  ++ httpx.optional-dependencies.socks
  ++ httpx.optional-dependencies.brotli;

  optional-dependencies = {
    api = [
      fastapi
      uvicorn
    ];
    mcp = [
      mcp
    ];
    dht = [
      fastapi
      uvicorn
      trio
    ];
  };

  nativeCheckInputs = [ versionCheckHook ];
  versionCheckProgramArg = "version";

  pythonImportsCheck = [ "ddgs" ];

  meta = {
    description = "A metasearch library that aggregates results from diverse web search services";
    mainProgram = "ddgs";
    homepage = "https://github.com/deedy5/ddgs";
    changelog = "https://github.com/deedy5/ddgs/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ drawbu ];
  };
})
