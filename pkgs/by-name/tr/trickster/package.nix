{
  lib,
  buildGoModule,
  fetchFromGitHub,
  go,
  nixosTests,
}:

buildGoModule rec {
  pname = "trickster";
  version = "2.0.4";
  rev = "4595bd6a1ae1165ef497251ad85c646dadc8a925";

  src = fetchFromGitHub {
    owner = "trickstercache";
    repo = "trickster";
    rev = "v${version}";
    sha256 = "sha256-R1IE2wnS30hcDS7B7evZ/RQsiKs27Z80RmY3zof/ZKs=";
  };

  vendorHash = "sha256-HbI4Odf22Vu8BhIvBpkDMyaEbKfY9DNSdX1Zdx7d0gc=";

  subPackages = [ "cmd/trickster" ];

  ldflags = [
    "-extldflags '-static'"
    "-s"
    "-w"
  ]
  ++ (lib.mapAttrsToList (n: v: "-X main.application${n}=${v}") {
    BuildTime = "1970-01-01T00:00:00+0000";
    GitCommitID = rev;
    GoVersion = "go${go.version}}";
    GoArch = "${go.GOARCH}";
  });

  # Tests are broken.
  doCheck = false;

  passthru.tests = { inherit (nixosTests) trickster; };

  meta = {
    description = "Reverse proxy cache and time series dashboard accelerator";
    mainProgram = "trickster";
    longDescription = ''
      Trickster is a fully-featured HTTP Reverse Proxy Cache for HTTP
      applications like static file servers and web APIs.
    '';
    homepage = "https://trickstercache.org/";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ _1000101 ];
    platforms = lib.platforms.linux;
  };
}
