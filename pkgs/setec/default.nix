{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule {
  pname = "setec";
  version = "0-unstable-2027-01-01";

  src = fetchFromGitHub {
    owner = "tailscale";
    repo = "setec";
    rev = "7eee0bfb8a50c8734fbd7404971143196a56234d";
    hash = "sha256-GbDvp67F/mG1ICr6jrGjmegdxtf3fSJNIsWT3tvhK08=";
  };

  vendorHash = "sha256-6+PhBvg3/Z1543/zjtFAaAp1JQ93jSEBhhLm/xVXOSg=";

  ldflags = [
    "-s"
    "-w"
  ];

  doCheck = false;

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=branch"
    ];
  };

  meta = {
    description = "A secrets management service that uses Tailscale for access control";
    homepage = "https://github.com/tailscale/setec";
    license = lib.licenses.bsd3;
    maintainers = with lib.maintainers; [ devusb ];
    mainProgram = "setec";
  };
}
