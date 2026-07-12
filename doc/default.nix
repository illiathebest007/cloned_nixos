{
  pkgs ? (import ../ci { }).docPkgs,
  nixpkgs ? { },
}:

let
  bundledModularServiceModules = pkgs.lib.mapAttrs (_: pkg: pkg.services) (
    import ../pkgs/top-level/modular-services-bundled.nix pkgs
  );
in
pkgs.callPackage ./doc-support/package.nix { inherit nixpkgs bundledModularServiceModules; }
