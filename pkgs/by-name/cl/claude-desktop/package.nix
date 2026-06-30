{
  lib,
  fetchurl,
  stdenvNoCC,
  buildFHSEnv,

  ### Tools
  dpkg,
  autoPatchelfHook,
  makeWrapper,

  ### Electron/Chromium
  nss,
  nspr,
  mesa,
  alsa-lib,
  libxkbcommon,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  at-spi2-atk,
  at-spi2-core,
  cups,
  dbus,
  gtk3,
  pango,
  cairo,
  expat,
  glib,
  systemd,

  ### For virtiofsd
  libseccomp,
  libcap_ng,

  ### For keyring support
  libsecret,

  ### For Cowork QEMU
  qemu,
  OVMF,

  ### For Cowork VM virtiofsd
  virtiofsd,

  ### For ASAR patching
  asar,

  ### For extensions
  python3,
  nodejs,

  ### Sso login
  xdg-utils,

  ### Force a specific password store backend (e.g. "gnome-libsecret" for non-GNOME DEs)
  passwordStore ? null,
}:

let
  unwrapped = stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "claude-desktop";
    version = "1.17377.0";

    src =
      if stdenvNoCC.hostPlatform.system == "x86_64-linux" then
        fetchurl {
          url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${finalAttrs.version}_amd64.deb";
          hash = "sha256-VjyN+O47lXyiNBFZgDhulgAH7Yz8jMBMd9WKjUP2wBg=";
        }
      else if stdenvNoCC.hostPlatform.system == "aarch64-linux" then
        fetchurl {
          url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${finalAttrs.version}_arm64.deb";
          hash = "sha256-R1ms8ZtqyYH7rlzRwlqCjunG6Vz6nqTLjJzNfC/FOHE=";
        }
      else
        throw "Unsupported system: ${stdenvNoCC.hostPlatform.system}";

    nativeBuildInputs = [
      dpkg
      autoPatchelfHook
      makeWrapper
      asar
    ];

    buildInputs = [
      ### Electron/Chromium
      nss
      nspr
      mesa
      alsa-lib
      libxkbcommon
      libx11
      libxcb
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxrandr
      at-spi2-atk
      at-spi2-core
      cups
      dbus
      gtk3
      pango
      cairo
      expat
      glib
      systemd

      ### Bundled virtiofsd
      libseccomp
      libcap_ng

      ### For keyring support
      libsecret

      ### For Cowork QEMU
      qemu
      OVMF.fd

      ### For extensions
      python3
      nodejs

      ### For sso login
      xdg-utils
    ];

    unpackPhase = ''
      runHook preUnpack

      dpkg-deb --fsys-tarfile $src | tar --extract

      runHook postUnpack
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      mv usr/* $out

      runHook postInstall
    '';

    postFixup = ''
      # Patch app.asar for Cowork VM paths (OVMF firmware + virtiofsd)
      asarRoot=$out/lib/claude-desktop/resources
      if [ -d "$asarRoot" ] && [ -f "$asarRoot/app.asar" ]; then
        work=$(mktemp -d)

        asar extract "$asarRoot/app.asar" "$work/contents"

        if [ -f "$work/contents/.vite/build/index.js" ]; then
          substituteInPlace "$work/contents/.vite/build/index.js" \
            --replace-warn \
            '["/usr/share/OVMF/OVMF_CODE_4M.fd","/usr/share/OVMF/OVMF_CODE.fd"]' \
            '["${OVMF.fd}/FV/OVMF_CODE.fd"]' \
            --replace-warn \
            '["/usr/libexec/virtiofsd","/usr/bin/virtiofsd"]' \
            '["${virtiofsd}/bin/virtiofsd"]'
        else
          echo "Warning: .vite/build/index.js not found, Cowork VM patching skipped" >&2
        fi

        asar pack "$work/contents" "$work/app.asar" --unpack "{**/*.node,**/spawn-helper}"
        cp -f "$work/app.asar" "$asarRoot/app.asar"
        if [ -d "$work/app.asar.unpacked" ]; then
          rm -rf "$asarRoot/app.asar.unpacked"
          cp -r "$work/app.asar.unpacked" "$asarRoot/app.asar.unpacked"
        fi
        rm -rf "$work"
      fi

      wrapProgram $out/bin/claude-desktop \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ libsecret ]} \
        --prefix PATH : ${
          lib.makeBinPath [
            python3
            nodejs
            xdg-utils
          ]
        } \
        ${lib.optionalString (passwordStore != null) ''
          --add-flags "--password-store=${passwordStore}"
        ''}
    '';

    passthru.updateScript = ./update.sh;

    meta = {
      description = "Desktop application for Claude.ai";
      homepage = "https://claude.ai/download";
      license = lib.licenses.unfree;
      maintainers = with lib.maintainers; [ minegameYTB ];
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    };
  });

  fhsEnv = buildFHSEnv {
    pname = "claude-desktop-fhsenv";
    inherit (unwrapped) version;

    targetPkgs =
      pkgs: with pkgs; [
        unwrapped
        glibc
        qemu
        python3
        nodejs
        libsecret
      ];

    extraBuildCommands = ''
      ### OVMF firmware
      mkdir -p "$out/usr/share/OVMF"
      ln -s ${OVMF.fd}/FV/OVMF_CODE.fd  "$out/usr/share/OVMF/OVMF_CODE.fd"
      ln -s ${OVMF.fd}/FV/OVMF_CODE.fd  "$out/usr/share/OVMF/OVMF_CODE_4M.fd"
      ln -s ${OVMF.fd}/FV/OVMF_VARS.fd  "$out/usr/share/OVMF/OVMF_VARS.fd"

      ### virtiofsd fallback paths
      mkdir -p "$out/usr/libexec" "$out/usr/bin"
      ln -s ${virtiofsd}/bin/virtiofsd "$out/usr/libexec/virtiofsd"
      ln -s ${virtiofsd}/bin/virtiofsd "$out/usr/bin/virtiofsd"
    ''
    + lib.optionalString (stdenvNoCC.hostPlatform.isAarch64) ''
      ### AAVMF firmware (used when process.arch = "arm64")
      mkdir -p "$out/usr/share/AAVMF"
      ln -s ${OVMF.fd}/FV/AAVMF_CODE.fd  "$out/usr/share/AAVMF/AAVMF_CODE.fd"
      ln -s ${OVMF.fd}/FV/AAVMF_VARS.fd  "$out/usr/share/AAVMF/AAVMF_VARS.fd"
    '';

    extraBwrapArgs = [
      "--dev-bind-try /dev/kvm /dev/kvm"
      "--dev-bind-try /dev/vhost-vsock /dev/vhost-vsock"
      "--dev-bind-try /dev/vhost-net /dev/vhost-net"
      "--dev-bind-try /dev/net/tun /dev/net/tun"
    ];

    extraInstallCommands = ''
      mkdir -p "$out/share"
      ln -s ${unwrapped}/share/* "$out/share/"
    '';

    runScript = "${unwrapped}/bin/claude-desktop";

    dieWithParent = false;
  };
in
stdenvNoCC.mkDerivation {
  pname = "claude-desktop";
  inherit (unwrapped) version;
  strictDeps = true;
  __structuredAttrs = true;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p "$out/bin" "$out/share"
    ln -s ${fhsEnv}/bin/claude-desktop-fhsenv "$out/bin/claude-desktop"
    ln -s ${fhsEnv}/share/* "$out/share/"
  '';

  inherit (unwrapped) meta;
  passthru = unwrapped.passthru // {
    inherit unwrapped fhsEnv;
  };
}
