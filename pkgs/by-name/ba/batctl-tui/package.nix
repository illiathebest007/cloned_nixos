{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
let
  version = "2026.3.13";
in

buildGoModule {
  pname = "batctl-tui";
  inherit version;

  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Ooooze";
    repo = "batctl";
    rev = "v${version}";
    hash = "sha256-beRADDp3jqrM32ghaPz0IZLT9ZnHO1hnbCkeRz1h5bE=";
  };

  vendorHash = "sha256-irJksXupZGHzZ5vbFeI9laKi5+LyATc1lMxpMLLl69w=";

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${version}"
  ];

  meta = {
    description = "Battery charge threshold manager for Linux laptops";
    homepage = "https://github.com/Ooooze/batctl";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ nuexq ];
    mainProgram = "batctl";
  };
}
