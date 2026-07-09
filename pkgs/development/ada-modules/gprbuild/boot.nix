{
  stdenv,
  lib,
  fetchFromGitHub,
  fetchpatch2,
  gnat,
  which,
  xmlada, # for src
}:

let
  version = "25.0.0";

  gprconfig_kb = stdenv.mkDerivation (finalAttrs: {
    pname = "gprconfig-kb";
    inherit version;

    src = fetchFromGitHub {
      owner = "AdaCore";
      repo = "gprconfig_kb";
      tag = "v${finalAttrs.version}";
      hash = "sha256-Oax3Aq+XHiMd823jtVUy43j4Sk7jVfD4cueDCLC0oSc=";
    };

    installPhase = ''
      mkdir -p $out
      cp -r . $out
    '';

    meta = {
      description = "GPRbuild compiler knowledge base";
      homepage = "https://github.com/AdaCore/gprconfig_kb";
    };
  });
in
stdenv.mkDerivation (finalAttrs: rec {
  pname = "gprbuild-boot";
  inherit version;

  src = fetchFromGitHub {
    name = "gprbuild-${version}";
    owner = "AdaCore";
    repo = "gprbuild";
    rev = "v${version}";
    hash = "sha256-XEluJGBEWAixHg3NeL78sJqv9pooaDqEQO+vggGrGtc=";
  };

  nativeBuildInputs = [
    gnat
    which
  ];

  # Fix compilation with GNAT 16
  patches = lib.optionals (lib.versionAtLeast gnat.version "16") [
    # gpr-compilation-process.adb:44:29: error: operator for type "String" is not declared in "Env_Maps"
    (fetchpatch2 {
      url = "https://github.com/AdaCore/gprbuild/commit/6421e350274b3018a26bd058b1c90d033b053f71.patch?full_index=1";
      hash = "sha256-u9bmr8abmthlyHoeqW5nS2CnaxXmbx6WVwhemxVtw+0=";
    })
    # gpr-compilation-protocol.adb:981:13: error: "time_t" is undefined
    (fetchpatch2 {
      url = "https://github.com/AdaCore/gprbuild/commit/6b6be939d69d534beb7faca17664d7a1ffa9c81e.patch?full_index=1";
      hash = "sha256-YUjBvA4bBsrCB46o5WVHOZR6qOf2bkMg+A9qlystDbc=";
    })
  ];

  # This setupHook populates GPR_PROJECT_PATH which is used by
  # gprbuild to find dependencies. It works quite similar to
  # the pkg-config setupHook in the sense that it also splits
  # dependencies into GPR_PROJECT_PATH and GPR_PROJECT_PATH_FOR_BUILD,
  # but gprbuild itself doesn't support this, so we'll need to
  # introducing a wrapper for it in the future remains TODO.
  # For the moment this doesn't matter since we have no situation
  # were gprbuild is used to build something used at build time.
  setupHooks = [
    ./gpr-project-path-hook.sh
  ]
  ++ lib.optionals stdenv.targetPlatform.isDarwin [
    # This setupHook replaces the paths of shared libraries starting
    # with @rpath with the absolute paths on Darwin, so that the
    # binaries can be run without additional setup.
    ./gpr-project-darwin-rpath-hook.sh
  ];

  buildPhase = ''
    runHook preBuild

    rm -rf share/gprconfig
    cp -r ${finalAttrs.finalPackage.passthru.gprconfig_kb}/db share/gprconfig

    putUsage=gpr/src/gpr-util-put_resource_usage
    rm -f ''${putUsage}.adb
    ln -s "$PWD/''${putUsage}__unix.adb" ''${putUsage}.adb

    $CC -c $CFLAGS gpr/src/gpr_imports.c

    for bin in gprbuild gprconfig gprclean gprinstall gprname gprls; do
      gnatmake \
        -I$PWD/src \
        -I$PWD/gpr/src \
        -I${xmlada.src}/sax \
        -I${xmlada.src}/dom \
        -I${xmlada.src}/schema \
        -I${xmlada.src}/unicode \
        -I${xmlada.src}/input_sources \
        "$bin"-main \
        -o "$bin" \
        -largs gpr_imports.o
    done

    for lib in gprlib gprbind; do
      gnatmake \
        -I$PWD/src \
        -I$PWD/gpr/src \
        -I${xmlada.src}/sax \
        -I${xmlada.src}/dom \
        -I${xmlada.src}/schema \
        -I${xmlada.src}/unicode \
        -I${xmlada.src}/input_sources \
        "$lib" \
        -largs gpr_imports.o
    done

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    mkdir -p $out/libexec/gprbuild
    mkdir -p $out/share/gprconfig
    mkdir -p $out/share/gpr

    install -m755 gprbuild gprconfig gprclean gprinstall gprname gprls $out/bin
    install -m755 gprlib gprbind $out/libexec/gprbuild
    install -m644 share/gprconfig/*.xml $out/share/gprconfig
    install -m644 share/gprconfig/*.ent $out/share/gprconfig
    install -m644 share/_default.gpr $out/share/gpr/_default.gpr

    # Install custom compiler description which can detect nixpkgs'
    # GNAT wrapper as a proper Ada compiler. The default compiler
    # description expects the runtime library to be installed in
    # the same prefix which isn't the case for nixpkgs. As a
    # result, it would detect the unwrapped GNAT as a proper
    # compiler which is unable to produce working binaries.
    #
    # Our compiler description is very similar to the upstream
    # GNAT description except that we use a symlink in $out/nix-support
    # created by the cc-wrapper to find the associated runtime
    # libraries and use gnatmake instead of gnatls to find GNAT's
    # bin directory.

    install -m644 ${./nixpkgs-gnat.xml} $out/share/gprconfig/nixpkgs-gnat.xml

    runHook postInstall
  '';

  passthru = {
    inherit gprconfig_kb;
  };

  meta = {
    description = "Multi-language extensible build tool";
    homepage = "https://github.com/AdaCore/gprbuild";
    license = lib.licenses.gpl3Plus;
    maintainers = [ lib.maintainers.sternenseemann ];
    platforms = lib.platforms.all;
  };
})
