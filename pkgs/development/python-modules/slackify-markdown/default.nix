{
  buildPythonPackage,
  fetchFromGitHub,
  lib,
  markdown-it-py,
  setuptools,
}:

buildPythonPackage rec {
  pname = "slackify-markdown";
  version = "0.2.4";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "thesmallstar";
    repo = "slackify-markdown-python";
    tag = "v${version}";
    hash = "sha256-w5oldcu0oVvZe/dEfm2rdeSwU38K27EAUme1gCZA3ak=";
  };

  build-system = [ setuptools ];

  dependencies = [ markdown-it-py ];

  pythonImportsCheck = [ "slackify_markdown" ];

  meta = {
    description = "Convert markdown to Slack-compatible formatting";
    homepage = "https://github.com/thesmallstar/slackify-markdown-python";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ gdifolco ];
  };
}
