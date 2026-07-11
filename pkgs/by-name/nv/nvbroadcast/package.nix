{
  lib,
  stdenv,
  fetchFromGitHub,
  nixosTests,
  python313Packages,
  runCommand,
  wrapGAppsHook4,
  gobject-introspection,
  cairo,
  gdk-pixbuf,
  glib,
  graphene,
  gst_all_1,
  gtk4,
  libadwaita,
  libglvnd,
  libxcb,
  makeShellWrapper,
  pango,
  pipewire,
  psmisc,
  pulseaudio,
  v4l-utils,
  writeShellScript,
  zlib,
}:

let
  pythonDeps = with python313Packages; [
    av
    mediapipe
    numpy
    onnx
    onnxruntime
    pillow
    psutil
    pygobject3
    pyrnnoise
    scipy
  ];

  pythonPath = python313Packages.makePythonPath pythonDeps;

  requirementsCheck = writeShellScript "nvbroadcast-requirements-check" ''
    if [ -n "''${NVBROADCAST_SKIP_REQUIREMENTS_CHECK:-}" ]; then
      exit 0
    fi

    warn() {
      printf 'nvbroadcast: warning: %s\n' "$*" >&2
    }

    if [ ! -e /dev/nvidiactl ] && [ ! -e /proc/driver/nvidia/version ]; then
      warn "NVIDIA driver was not detected; upstream recommends NVIDIA driver 525 or newer."
    fi

    if command -v nvidia-smi >/dev/null 2>&1; then
      driver_version="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null)"
      driver_version="''${driver_version%%$'\n'*}"
      driver_major="''${driver_version%%.*}"
      case "$driver_major" in
        "" | *[!0-9]*)
          warn "could not read NVIDIA driver version; upstream recommends 525 or newer."
          ;;
        *)
          if [ "$driver_major" -lt 525 ]; then
            warn "NVIDIA driver $driver_version detected; upstream recommends 525 or newer."
          fi
          ;;
      esac
    elif [ -e /dev/nvidiactl ] || [ -e /proc/driver/nvidia/version ]; then
      warn "nvidia-smi is not in PATH; cannot verify upstream NVIDIA driver 525+ requirement."
    fi

    if [ ! -d /sys/module/v4l2loopback ]; then
      warn "v4l2loopback is not loaded; virtual camera output may be unavailable."
    fi

    if ! ${pipewire}/bin/pw-cli info 0 >/dev/null 2>&1; then
      warn "PipeWire does not appear reachable; camera/audio routing may fail."
    fi

    if ! ${pulseaudio}/bin/pactl info >/dev/null 2>&1; then
      warn "PulseAudio-compatible server does not appear reachable; virtual microphone routing may fail."
    fi
  '';
in
python313Packages.buildPythonApplication (finalAttrs: {
  pname = "nvbroadcast";
  version = "1.1.13";
  pyproject = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Hkshoonya";
    repo = "nvidia-broadcast-linux";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ZIyDMcbXJumMuEup5vytn0pPv5PsPeCB5FdkHvCrIrU=";
  };

  build-system = with python313Packages; [
    setuptools
    wheel
  ];

  pythonRelaxDeps = [
    "onnxruntime"
  ];

  pythonRemoveDeps = [
    # mediapipe already propagates opencv-contrib-python, which provides cv2.
    "opencv-python-headless"
  ];

  dependencies = pythonDeps;

  nativeBuildInputs = [
    gobject-introspection
    makeShellWrapper
    wrapGAppsHook4
  ];

  buildInputs = [
    cairo
    gdk-pixbuf
    glib
    graphene
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gtk4
    libadwaita
    pango
  ];

  # Upstream has no test suite in the release archive.
  doCheck = false;

  pythonImportsCheck = [ "nvbroadcast" ];

  dontWrapGApps = true;

  postPatch = ''
    # Keep downloaded model files outside the immutable Nix store.
    substituteInPlace src/nvbroadcast/video/effects.py \
      --replace-fail '_MODELS_DIR = Path(__file__).parent.parent.parent.parent / "models"' \
        '_MODELS_DIR = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "nvbroadcast" / "models"'

    substituteInPlace src/nvbroadcast/video/autoframe.py \
      --replace-fail '_MODELS_DIR = Path(__file__).parent.parent.parent.parent / "models"' \
        '_MODELS_DIR = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "nvbroadcast" / "models"'

    substituteInPlace src/nvbroadcast/video/face_landmarks.py \
      --replace-fail '_MODELS_DIR = Path(__file__).parent.parent.parent.parent / "models"' \
        '_MODELS_DIR = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "nvbroadcast" / "models"'

    substituteInPlace src/nvbroadcast/video/beautify.py \
      --replace-fail 'import urllib.request' $'import os\nimport urllib.request' \
      --replace-fail '_MODELS_DIR = Path(__file__).parent.parent.parent.parent / "models"' \
        '_MODELS_DIR = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "nvbroadcast" / "models"'

    substituteInPlace src/nvbroadcast/app.py \
      --replace-fail 'infer_h = b._MAX_INFER_HEIGHT if b else "?"' \
        'infer_h = getattr(b, "_MAX_INFER_HEIGHT", "?") if b else "?"'

    substituteInPlace src/nvbroadcast/core/dependency_installer.py \
      --replace-fail 'CUDA_RUNTIME_PACKAGES = [' $'RUNTIME_SITE = Path(os.environ.get("NVBROADCAST_RUNTIME_SITE", Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")) / "nvbroadcast" / "python" / f"python{sys.version_info.major}.{sys.version_info.minor}"))\n\n\ndef _ensure_runtime_site() -> Path:\n    RUNTIME_SITE.mkdir(parents=True, exist_ok=True)\n    runtime_site = str(RUNTIME_SITE)\n    if runtime_site not in sys.path:\n        sys.path.insert(0, runtime_site)\n    pythonpath = os.environ.get("PYTHONPATH", "")\n    paths = [path for path in pythonpath.split(os.pathsep) if path]\n    if runtime_site not in paths:\n        os.environ["PYTHONPATH"] = os.pathsep.join([runtime_site, *paths])\n    return RUNTIME_SITE\n\n\n_ensure_runtime_site()\n\n\nCUDA_RUNTIME_PACKAGES = [' \
      --replace-fail '        venv_pip = Path(sys.executable).parent / "pip"' \
        '        runtime_site = _ensure_runtime_site(); venv_pip = Path("${lib.getExe' python313Packages.pip "pip"}")' \
      --replace-fail '            cmd = [str(venv_pip), *install_args, "--progress-bar", "off"]' \
        '            cmd = [str(venv_pip), *install_args, "--target", str(runtime_site), "--progress-bar", "off"]'
  '';

  preFixup = ''
    makeWrapperArgs+=("''${gappsWrapperArgs[@]}")
  '';

  makeWrapperArgs = [
    "--prefix"
    "GST_PLUGIN_SYSTEM_PATH_1_0"
    ":"
    (lib.makeSearchPath "lib/gstreamer-1.0" [
      gst_all_1.gst-plugins-bad
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good
    ])
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    (lib.makeLibraryPath [
      cairo
      glib
      gtk4
      libadwaita
      libglvnd
      libxcb
      stdenv.cc.cc
      zlib
    ])
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [
      pipewire
      psmisc
      pulseaudio
      v4l-utils
    ])
    # Upstream launches child Python processes via sys.executable.
    "--prefix"
    "PYTHONPATH"
    ":"
    "$out/${python313Packages.python.sitePackages}:${pythonPath}"
  ];

  postFixup = ''
    mv "$out/bin/nvbroadcast" "$out/bin/.nvbroadcast-gapps-wrapped"
    makeShellWrapper "$out/bin/.nvbroadcast-gapps-wrapped" "$out/bin/nvbroadcast" \
      --run ${requirementsCheck}
  '';

  passthru = {
    tests = {
      help = runCommand "${finalAttrs.pname}-help-test" { } ''
        export MPLCONFIGDIR=$TMPDIR/matplotlib
        export NVBROADCAST_SKIP_REQUIREMENTS_CHECK=1
        export NVBROADCAST_RUNTIME_SITE=$TMPDIR/runtime-site
        ${lib.getExe finalAttrs.finalPackage} --help > help.txt
        ${finalAttrs.finalPackage}/bin/nvbroadcast-vcam --help > vcam-help.txt
        grep -F "Show help options" help.txt
        grep -F "Virtual Camera Service" vcam-help.txt
        ! grep -F "Runtime dependency installation is disabled" \
          ${finalAttrs.finalPackage}/${python313Packages.python.sitePackages}/nvbroadcast/core/dependency_installer.py
        grep -F 'getattr(b, "_MAX_INFER_HEIGHT", "?")' \
          ${finalAttrs.finalPackage}/${python313Packages.python.sitePackages}/nvbroadcast/app.py
        PYTHONPATH=${finalAttrs.finalPackage}/${python313Packages.python.sitePackages}:${pythonPath} \
          ${python313Packages.python.interpreter} -c '
        import os
        import sys
        import mediapipe
        import nvbroadcast.core.dependency_installer
        runtime_site = os.environ["NVBROADCAST_RUNTIME_SITE"]
        assert runtime_site in sys.path
        assert os.path.isdir(runtime_site)
        '
        touch $out
      '';

      inherit (nixosTests) nvbroadcast;
    };
  };

  meta = {
    description = "AI-powered virtual camera with background removal and noise cancellation";
    longDescription = ''
      NV Broadcast — Unofficial NVIDIA Broadcast for Linux and other OS.

      AI-powered virtual camera with background removal, blur, replacement,
      video enhancement, and noise cancellation. GPU accelerated. Open source.
    '';
    homepage = "https://github.com/Hkshoonya/nvidia-broadcast-linux";
    changelog = "https://github.com/Hkshoonya/nvidia-broadcast-linux/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    maintainers = with lib.maintainers; [ Tenshock ];
    mainProgram = "nvbroadcast";
    platforms = python313Packages.mediapipe.meta.platforms;
  };
})
