{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  nix-update-script,
}:

buildNpmPackage {
  pname = "coc-markdownlint";
  version = "0-unstable-2026-07-01";

  src = fetchFromGitHub {
    owner = "fannheyward";
    repo = "coc-markdownlint";
    rev = "b6737525712e1e9bba9bf41b5d84d545bab3530b";
    hash = "sha256-G/xnr7D//FpdrrDNo7ncsnEmShxcAUKOMfieOKYR7BY=";
  };

  npmDepsHash = "sha256-jd8BpP2QKLEB05xm+DuMiEgRZVgSUDYyLJmVdY9ztD0=";

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Markdownlint extension for coc.nvim";
    homepage = "https://github.com/fannheyward/coc-markdownlint";
    license = lib.licenses.mit;
    maintainers = [ ];
  };
}
