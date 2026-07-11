{
  lib,
  stdenv,
  fetchurl,
  unzip,
}:

{ version, src, ... }:

let
  # Pub version -> prebuilt artifact version (from version.txt) and hash.
  # Artifacts: https://rive-flutter-artifacts.rive.app/rive_native_versions/<ver>/rive_native_artifacts_linux.zip
  artifactMeta =
    {
      "0.1.5" = {
        artifactVersion = "0.1.5+1";
        hash = "sha256-+C2l7fT9k7p0NpF4fTGWsb43urokMcePFadAOhkSwLo=";
      };
    }
    .${version} or (throw ''
      Unsupported version of pub 'rive_native': '${version}'
      Please add artifactVersion/hash for Linux prebuilts in
      pkgs/development/compilers/dart/package-source-builders/rive_native.
    '');

  artifacts = fetchurl {
    url = "https://rive-flutter-artifacts.rive.app/rive_native_versions/${
      builtins.replaceStrings [ "+" ] [ "%2B" ] artifactMeta.artifactVersion
    }/rive_native_artifacts_linux.zip";
    inherit (artifactMeta) hash;
  };
in
stdenv.mkDerivation {
  pname = "rive_native";
  inherit version src;
  inherit (src) passthru;

  nativeBuildInputs = [ unzip ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    cp -r . $out
    chmod -R u+w $out

    # layout expected by linux/CMakeLists.txt: linux/bin/lib/release/*.a
    mkdir -p $out/linux/bin
    unzip -qo ${artifacts} -d $out/linux/bin

    # Skip `dart run rive_native:setup` (network) during CMake; libs are vendored.
    touch $out/linux/rive_marker_linux_development

    runHook postInstall
  '';
}
