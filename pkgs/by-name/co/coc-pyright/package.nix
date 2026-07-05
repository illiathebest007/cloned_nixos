{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  nix-update-script,
}:

buildNpmPackage {
  pname = "coc-pyright";
  version = "0-unstable-2026-07-01";

  src = fetchFromGitHub {
    owner = "fannheyward";
    repo = "coc-pyright";
    # No tagged releases, this commit corresponds to the latest release of the package.
    rev = "6791f8ecde22d5dbf329f117f9c5a8598925d9c7";
    hash = "sha256-udt9Aylkfn4Efnbwhqd2YMsX4uSfd5k4O/INQPJwEWg=";
  };

  npmDepsHash = "sha256-R3raKYqZm+EBmGnJl47l2T8yi5sptl+RIWLIwBIL4jw=";

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Pyright extension for coc.nvim";
    homepage = "https://github.com/fannheyward/coc-pyright";
    license = lib.licenses.mit;
    maintainers = [ ];
  };
}
