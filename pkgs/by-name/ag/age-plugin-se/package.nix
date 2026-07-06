{
  lib,
  fetchFromGitHub,
  llvmPackages,
  nix-update,
  python3,
  swiftPackages,
  swift,
  swiftpm,
  writeShellApplication,
}:
let
  inherit (llvmPackages) stdenv;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "age-plugin-se";
  version = "0.2.1";

  src = fetchFromGitHub {
    owner = "remko";
    repo = "age-plugin-se";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ga9EYfvscXf8VHSptjgnjaeZT+D/69PAr/s53JOHG20=";
  };

  nativeBuildInputs = [
    swift
    swiftpm
  ];

  env = lib.optionalAttrs stdenv.hostPlatform.isLinux {
    # Can't find libdispatch without this on NixOS. (swift 5.8)
    LD_LIBRARY_PATH = "${swiftPackages.Dispatch}/lib";
  };

  postPatch =
    let
      swift-crypto = fetchFromGitHub {
        owner = "apple";
        repo = "swift-crypto";
        # Keep the direct swift-crypto dependency local instead of letting SwiftPM fetch it.
        tag = "3.7.1";
        hash = "sha256-zxmHxTryAezgqU5qjXlFFThJlfUsPxb1KRBan4DSm9A=";
      };
    in
    ''
      make patch-package-swift-legacy
      ln -s ${swift-crypto} swift-crypto
      substituteInPlace Package.swift --replace-fail 'url: "https://github.com/apple/swift-crypto.git"' 'path: "./swift-crypto"), //'
    '';

  makeFlags = [
    "PREFIX=$(out)"
    "RELEASE=1"
  ];

  passthru.updateScript = lib.getExe (writeShellApplication {
    name = "update-age-plugin-se";

    runtimeInputs = [
      nix-update
      python3
    ];

    text = ''
      set -euo pipefail

      python3 - <<'PY'
      import json
      import re
      import subprocess
      import sys
      import urllib.request

      repo = "remko/age-plugin-se"
      nixpkgs_swift_version = "${swift.version}"

      def fetch(url):
          request = urllib.request.Request(
              url,
              headers={
                  "Accept": "application/vnd.github+json",
                  "User-Agent": "nixpkgs-age-plugin-se-updater",
              },
          )
          with urllib.request.urlopen(request) as response:
              return response.read().decode()

      def version_tuple(version):
          return tuple(int(part) for part in version.split("."))

      def version_lte(left, right):
          left_parts = version_tuple(left)
          right_parts = version_tuple(right)
          length = max(len(left_parts), len(right_parts))
          left_parts += (0,) * (length - len(left_parts))
          right_parts += (0,) * (length - len(right_parts))
          return left_parts <= right_parts

      def parse_swift_tools_version(package_swift):
          match = re.search(r"^// swift-tools-version:\s*([0-9]+(?:\.[0-9]+)*)", package_swift, re.MULTILINE)
          if not match:
              raise RuntimeError("Could not find swift-tools-version in upstream Package.swift")
          return match.group(1)

      def parse_legacy_swift_tools_version(makefile):
          match = re.search(r"(?ms)^patch-package-swift-legacy:\n((?:\t.*\n?)+)", makefile)
          if not match:
              return None
          legacy_match = re.search(r"swift-tools-version:\s*([0-9]+(?:\.[0-9]+)*)", match.group(1))
          return legacy_match.group(1) if legacy_match else None

      tags = json.loads(fetch(f"https://api.github.com/repos/{repo}/tags"))
      latest_tag = next(
          (
              tag["name"]
              for tag in tags
              if re.fullmatch(r"v[0-9]+(?:\.[0-9]+)+", tag["name"])
          ),
          None,
      )
      if latest_tag is None:
          raise RuntimeError("Could not find a version tag for age-plugin-se")

      package_swift = fetch(f"https://raw.githubusercontent.com/{repo}/{latest_tag}/Package.swift")
      makefile = fetch(f"https://raw.githubusercontent.com/{repo}/{latest_tag}/Makefile")
      declared_swift_tools = parse_swift_tools_version(package_swift)
      legacy_swift_tools = parse_legacy_swift_tools_version(makefile)

      if version_lte(declared_swift_tools, nixpkgs_swift_version):
          print(f"upstream Swift tools {declared_swift_tools} is supported by nixpkgs Swift {nixpkgs_swift_version}")
      elif legacy_swift_tools is not None and version_lte(legacy_swift_tools, nixpkgs_swift_version):
          print(
              f"upstream Swift tools {declared_swift_tools} exceeds nixpkgs Swift {nixpkgs_swift_version}; "
              f"allowing update because patch-package-swift-legacy lowers it to {legacy_swift_tools}"
          )
      else:
          legacy_message = f"; legacy patch lowers to {legacy_swift_tools}" if legacy_swift_tools else ""
          sys.exit(
              f"age-plugin-se {latest_tag} requires Swift tools {declared_swift_tools}, "
              f"but nixpkgs Swift is {nixpkgs_swift_version}{legacy_message}. "
              "Update nixpkgs Swift first or keep the age-plugin-se PR blocked."
          )

      subprocess.run(
          [
              "nix-update",
              "age-plugin-se",
              f"--version={latest_tag.removeprefix('v')}",
          ],
          check=True,
      )
      PY
    '';
  });

  meta = {
    description = "Age plugin for Apple's Secure Enclave";
    homepage = "https://github.com/remko/age-plugin-se/";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [
      onnimonni
      remko
    ];
    mainProgram = "age-plugin-se";
    platforms = lib.platforms.unix;
  };
})
