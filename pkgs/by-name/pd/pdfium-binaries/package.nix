{
  lib,
  stdenv,
  fetchzip,
  python3Packages,
  withV8 ? false,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "pdfium-binaries";
  version = "7920";

  src =
    let
      selectSystem =
        attrs:
        attrs.${stdenv.hostPlatform.system} or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
      system = selectSystem {
        x86_64-linux = "linux-x64";
        aarch64-linux = "linux-arm64";
        x86_64-darwin = "mac-x64";
        aarch64-darwin = "mac-arm64";
      };
    in
    fetchzip {
      url = "https://github.com/bblanchon/pdfium-binaries/releases/download/chromium%2F${finalAttrs.version}/pdfium${lib.optionalString withV8 "-v8"}-${system}.tgz";
      hash =
        if withV8 then
          selectSystem {
            x86_64-linux = "sha256-QmCfjjy7L8U277R1kED0K8PKLdoTOIuVqmzuVuo17P8=";
            aarch64-linux = "sha256-rhozWKxgvQV8FIx6g+VmTB5Kp60uYjNa0Jv0vYXUwg0=";
            x86_64-darwin = "sha256-IHagwOBaEPcWOxqynOD/9UxCPjuadr+5l+SghKwCUc8=";
            aarch64-darwin = "sha256-zefU2NMlaeVgUyCsPl36JwQTyQ58JYboM5SJ6UNZH+A=";
          }
        else
          selectSystem {
            x86_64-linux = "sha256-7AjlqByUnfPtRNhLwEfUuL4n2WZBCFPFpQzKkYr5rM8=";
            aarch64-linux = "sha256-euH9zpWYebwZb+dNalvEdFz88GfUV3MzLNEZC39SIiU=";
            x86_64-darwin = "sha256-f4JgqQJ9ELLkF6Ge1yvT2dtkBydpOPIS7DXCv06v78c=";
            aarch64-darwin = "sha256-1UrQMORGqJX7miQyeKcNCSQXv0JOMMrtbLK+t9gX9L4=";
          };
      stripRoot = false;
    };

  installPhase = ''
    runHook preInstall

    cp -r . $out

    runHook postInstall
  '';

  passthru = {
    updateScript = ./update.sh;
    tests = {
      inherit (python3Packages) pypdfium2;
    };
  };

  meta = {
    description = "Binary distribution of PDFium";
    homepage = "https://github.com/bblanchon/pdfium-binaries";
    license = with lib.licenses; [
      asl20
      mit
    ];
    sourceProvenance = with lib.sourceTypes; [ binaryBytecode ];
    maintainers = [ ];
    platforms = [
      "aarch64-linux"
      "aarch64-darwin"
      "x86_64-linux"
      "x86_64-darwin"
    ];
  };
})
