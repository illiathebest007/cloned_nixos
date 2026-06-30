{
  lib,
  fetchFromGitHub,
  buildGoModule,
  buildNpmPackage,
  ffmpeg,
  fetchNpmDeps,
  nix-update-script,
  stdenv,

  makeDesktopItem,
  copyDesktopItems,
  callPackage,
  # we use the same electron as upstream
  denshi-electron ? callPackage ./electron.nix { },
  mpv-prism ? callPackage ./mpv-prism.nix { },
}:
let
  version = "3.9.0";
  src = fetchFromGitHub {
    owner = "5rahim";
    repo = "seanime";
    tag = "v${version}";
    hash = "sha256-S2r2YqHhLSHMBKMiWK2S9SUqP0IRAgCCmrnGehRqD4Y=";
  };

  mpvPrismTarget = if stdenv.hostPlatform.isDarwin then "darwin-arm64" else "linux-x64";

  seanime-web =
    {
      npmBuildScript ? "build",
      installPhase ? ''
        runHook preInstall

        mkdir $out
        cp -r seanime-web/out $out/web

        runHook postInstall
      '',
    }:
    buildNpmPackage {
      pname = "seanime-web";
      inherit
        src
        version
        npmBuildScript
        installPhase
        ;

      patches = [ ./default-disable-update-check.patch ];

      npmBuildFlags = [
        "--prefix"
        "seanime-web"
      ];

      npmRoot = "seanime-web";
      npmDeps = fetchNpmDeps {
        src = "${src}/seanime-web";
        hash = "sha256-RqmuPGYnCRVX427y7fHabINSeGN4fokmGHp7jMFmwN0=";
      };
    };
in
buildGoModule (finalAttrs: {
  pname = "seanime";
  inherit src version;

  preBuild = ''
    cp -r ${seanime-web { }}/web .

    # .github scripts redeclare main
    rm -rf .github
  '';

  vendorHash = "sha256-cLUD6UvGQiOwuLlfScDPCvwmf3L66DIsBF/Gc1aWgrY=";

  subPackages = [ "." ];

  doCheck = false; # broken in clean environments

  ldflags = [
    "-s"
    "-w"
  ];

  # for transcoding
  makeWrapperArgs = [
    "--prefix PATH : ${
      lib.makeBinPath [
        ffmpeg
      ]
    }"
  ];

  passthru.denshi = buildNpmPackage {
    pname = "seanime-denshi";

    inherit src version;

    sourceRoot = "${src.name}/seanime-denshi";

    npmDepsHash = "sha256-tSyCDfX79UvqUFXNQZMm/dpPfze5WmB5ZtBSrs5ugSE=";

    nativeBuildInputs = [
      copyDesktopItems
    ];

    patches = [ ./fix-paths.patch ];

    postPatch = ''
        substituteInPlace src/main.js --replace-fail SEANIME_BIN ${lib.getExe finalAttrs.finalPackage}

        substituteInPlace package.json \
          --replace-fail '"asar": true,' '"asar": true,
      "asarUnpack": [
        "node_modules/@mpv-prism/electron/native-builds/**"
      ],'
    '';

    preBuild = ''
      cp -r ${
        seanime-web {
          npmBuildScript = "build:denshi";
          installPhase = ''
            runHook preInstall

            mkdir $out
            cp -r seanime-web/out-denshi $out/web-denshi

            runHook postInstall
          '';
        }
      }/web-denshi .

      mkdir -p "node_modules/@mpv-prism/electron/native-builds/${mpvPrismTarget}"
      cp -r ${mpv-prism}/. "node_modules/@mpv-prism/electron/native-builds/${mpvPrismTarget}/"
    '';

    env.ELECTRON_SKIP_BINARY_DOWNLOAD = "1";

    npmRebuildFlags = [ "--ignore-scripts" ];

    buildPhase = ''
      runHook preBuild

      ${
        if stdenv.hostPlatform.isDarwin then
          ''
            cp -r ${denshi-electron.dist}/Electron.app ./
            find ./Electron.app -name 'Info.plist' -exec chmod +rw {} \;

            npm exec electron-builder -- \
              --dir \
              -c.mac.identity=null \
              -c.electronDist=./ \
              -c.electronVersion=${denshi-electron.version} \
              -c.extraMetadata.version=v${finalAttrs.version}
          ''
        else
          ''
            npm exec electron-builder -- \
              --dir \
              -c.electronDist=${denshi-electron.dist} \
              -c.electronVersion=${denshi-electron.version} \
              -c.extraMetadata.version=v${finalAttrs.version}
          ''
      }

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      ${
        if stdenv.hostPlatform.isDarwin then
          ''
            mkdir -p $out/{Applications,bin}
            cp -r dist/mac*/"Seanime Denshi.app" $out/Applications
            makeWrapper "$out/Applications/Seanime Denshi.app/Contents/MacOS/Seanime Denshi" $out/bin/seanime-denshi
          ''
        else
          ''
            mkdir -p $out/share/seanime-denshi
            cp -r dist/*-unpacked/{locales,resources{,.pak}} $out/share/seanime-denshi

            makeWrapper ${lib.getExe denshi-electron} $out/bin/seanime-denshi \
              --add-flags $out/share/seanime-denshi/resources/app.asar \
              --inherit-argv0

            for size in 16 18 24 32 48 64 128 256 512 1024; do
              install -Dm644 "assets/"$size"x"$size".png" "$out/share/icons/hicolor/"$size"x"$size"/apps/seanime-denshi.png"
            done
          ''
      }

      runHook postInstall
    '';

    desktopItems = [
      (makeDesktopItem {
        name = "seanime-denshi";
        type = "Application";
        desktopName = "Seanime Denshi";
        comment = "Desktop client for Seanime.";
        icon = "seanime-denshi";
        exec = "seanime-denshi";
        categories = [
          "AudioVideo"
          "Player"
          "Video"
        ];
      })
    ];

    meta.platforms = [
      "x86_64-linux"
      "aarch64-darwin"
    ];
  };

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Open-source media server for anime and manga";
    homepage = "https://seanime.app";
    changelog = "https://github.com/5rahim/seanime/blob/main/CHANGELOG.md";
    mainProgram = "seanime";
    license = lib.licenses.gpl3;
    maintainers = with lib.maintainers; [
      ern775
      thegu5
    ];
  };
})
