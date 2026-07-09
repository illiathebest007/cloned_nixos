{
  lib,
  stdenvNoCC,
  fetchurl,
  installShellFiles,
  writableTmpDirAsHomeHook,
}:
let
  stdenv = stdenvNoCC;
  arch =
    with stdenv.hostPlatform;
    if isx86_64 then
      "amd64"
    else if isAarch64 then
      "arm64"
    else if isi686 then
      "386"
    else if isPower64 && isLittleEndian then
      "ppc64le"
    else if isS390x then
      "s390x"
    else
      throw "Unsupported arch: ${stdenv.hostPlatform.system}";
  platform =
    if stdenv.hostPlatform.isDarwin && stdenv.hostPlatform.isAarch64 then
      "macos_arm64"
    else if stdenv.hostPlatform.isDarwin then
      "macos"
    else
      "linux_${arch}";
in
stdenv.mkDerivation (finalAttrs: {
  pname = "ibmcloud-cli";
  version = "2.45.0";

  src = fetchurl {
    url = "https://download.clis.cloud.ibm.com/ibm-cloud-cli/${finalAttrs.version}/binaries/IBM_Cloud_CLI_${finalAttrs.version}_${platform}.tgz";
    hash =
      {
        "x86_64-darwin" = "sha256-zB0S9AyXZeclIN3UZ4Y8MIQA9CnZK9NIh4pyozDgc9c=";
        "aarch64-darwin" = "sha256-h/bS5V4gVxGHQOY+y0E9rtJhKgExPFOyAEv5pfiQRsA=";
        "x86_64-linux" = "sha256-hQUOlvhHIsI/uGGXkCzVSq3g+GtDJfWTQ5gEg9NL66o=";
        "aarch64-linux" = "sha256-oXUAwGazMfwAmvr9g1BeYImRG0F/efQp5cuNK+BHUDw=";
        "i686-linux" = "sha256-jfP3uSPRxSEoK1JlR9NHsZITMTf0HSywdkSyDA1ROqQ=";
        "powerpc64le-linux" = "sha256-tSzT+NbuRjVj0xPyVVCx5TPMF1t/AdLTXyuOHBJuyic=";
        "s390x-linux" = "sha256-rKjcb/Hg48lN1H/2GmX6yG/YMvPSwwyxmLCeZqz9RbI=";
      }
      .${stdenv.hostPlatform.system} or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
  };

  nativeBuildInputs = [
    installShellFiles
    writableTmpDirAsHomeHook
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 ibmcloud $out/bin/ibmcloud
    mkdir -p $out/share/ibmcloud
    cp LICENSE NOTICE $out/share/ibmcloud
    installShellCompletion --cmd ibmcloud --bash <($out/bin/ibmcloud --generate-bash-completion)

    runHook postInstall
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Command line client for IBM Cloud";
    homepage = "https://cloud.ibm.com/docs/cli";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ emilytrau ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "i686-linux"
      "powerpc64le-linux"
      "s390x-linux"
    ]
    ++ lib.platforms.darwin;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "ibmcloud";
  };
})
