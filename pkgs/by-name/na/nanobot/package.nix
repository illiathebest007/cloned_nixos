{
  buildNpmPackage,
  fetchFromGitHub,
  lib,
  python3Packages,
  runCommand,
}:
let
  pname = "nanobot";
  version = "0.2.2";

  src = fetchFromGitHub {
    owner = "HKUDS";
    repo = "nanobot";
    tag = "v${version}";
    hash = "sha256-Q6KjSyDoqnBMYSZStQXg740Czdgx1TvxzZO2zKxvBOg=";
  };

  # The WebUI ships as Vite sources under `webui/`; the build writes its
  # output to `../nanobot/web/dist` (relative to `webui/`), which stays inside
  # the source tree, so we build it as a separate derivation and re-inject the
  # resulting assets into the Python build.
  frontend = buildNpmPackage {
    pname = "nanobot-webui";
    inherit version src;
    sourceRoot = "${src.name}/webui";

    # Upstream's committed package-lock.json is missing most `resolved` URLs,
    # which breaks the npm deps fetcher. Replace it with a regenerated copy
    # that has all tarball URLs filled in. The deps FOD and the main build
    # both see this patched lockfile.
    # Upstream's vite config writes to `../nanobot/web/dist`, outside the
    # writable build directory; redirect the build to a local `dist/` that we
    # copy into place in installPhase.
    postPatch = ''
      cp ${./webui-package-lock.json} package-lock.json
      substituteInPlace vite.config.ts \
        --replace-fail 'outDir: path.resolve(__dirname, "../nanobot/web/dist")' 'outDir: path.resolve(__dirname, "dist")'
    '';

    npmDepsHash = "sha256-CD2dKbyxfbBQ1098m/Dn8c7xavIkbxZmLSRyTLZUNmk=";
    npmDepsFetcherVersion = 2;

    npmBuildScript = "build";

    installPhase = ''
      runHook preInstall

      mkdir -p $out/share/nanobot-webui
      cp -r dist/. $out/share/nanobot-webui/

      runHook postInstall
    '';
  };
in
python3Packages.buildPythonApplication (finalAttrs: {
  inherit pname version src;
  pyproject = true;
  __structuredAttrs = true;

  build-system = with python3Packages; [ hatchling ];

  # The upstream hatch build hook (`hatch_build.py`) builds the WebUI with
  # bun/npm at wheel-build time. We build the frontend separately above and
  # stage it before the Python build, so ask the hook to stay out of the way.
  env.NANOBOT_SKIP_WEBUI_BUILD = "1";

  preBuild = ''
    mkdir -p nanobot/web/dist
    cp -r ${frontend}/share/nanobot-webui/. nanobot/web/dist/
  '';

  pythonRelaxDeps = [
    "boto3"
    "dulwich"
    "filelock"
    "json-repair"
    "pypdf"
    "qq-botpy"
  ];

  dependencies =
    with python3Packages;
    [
      anthropic
      boto3
      chardet
      croniter
      ddgs
      dingtalk-stream
      dulwich
      filelock
      httpx
      jinja2
      json-repair
      lark-oapi
      loguru
      lxml-html-clean
      mcp
      msgpack
      oauth-cli-kit
      openai
      openpyxl
      prompt-toolkit
      pydantic
      pydantic-settings
      pypdf
      python-docx
      python-pptx
      python-socketio
      python-socks
      python-telegram-bot
      pyyaml
      qq-botpy
      questionary
      readability-lxml
      rich
      slack-sdk
      slackify-markdown
      socksio
      tiktoken
      typer
      websocket-client
      websockets
    ]
    ++ python-telegram-bot.optional-dependencies.socks
    ++ python-telegram-bot.optional-dependencies.webhooks;

  # `wecom` and `olostep` upstream extras are omitted: their Python packages
  # (wecom-aibot-sdk-python, olostep) are not packaged in nixpkgs.
  optional-dependencies = with python3Packages; {
    api = [ aiohttp ];
    azure = [ azure-identity ];
    discord = [ discordpy ];
    langsmith = [ langsmith ];
    matrix = [
      aiohttp
      matrix-nio
      mistune
      nh3
    ];
    msteams = [
      cryptography
      pyjwt
    ];
    pdf = [ pymupdf ];
    weixin = [
      pillow
      pycryptodome
      qrcode
    ];
  };

  pythonImportsCheck = [ "nanobot" ];

  passthru = {
    inherit frontend;
    # nanobot prints "🐈 nanobot v0.2.2", so the whole-word matcher in
    # testers.testVersion cannot be used; check for the version substring.
    tests.version =
      runCommand "${pname}-test-version" { nativeBuildInputs = [ finalAttrs.finalPackage ]; }
        ''
          ${lib.getExe finalAttrs.finalPackage} --version | grep -F "${version}"
          touch $out
        '';
    updateScript = ./update.sh;
  };

  meta = {
    description = "Lightweight, open-source personal AI agent for tools, chats, and workflows";
    homepage = "https://github.com/HKUDS/nanobot";
    changelog = "https://github.com/HKUDS/nanobot/releases/tag/${src.tag}";
    license = lib.licenses.mit;
    mainProgram = "nanobot";
    maintainers = with lib.maintainers; [ gdifolco ];
  };
})
