{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule rec {
  pname = "simple-proxy";
  version = "1.5.0";

  src = fetchFromGitHub {
    owner = "jthomperoo";
    repo = "simple-proxy";
    rev = "v${version}";
    hash = "sha256-Ks1OOHd7nePEGEqiyRzxPMU1I1TMH87yXKgKQzaEelc=";
  };

  vendorHash = "sha256-SaWChJU9n7cCNg4szKYgfGiEQBkXbbxIsqDKe8G0C7c=";

  ldflags = [
    "-s"
    "-w"
  ];

  meta = {
    description = "Simple HTTP/HTTPS proxy - designed to be distributed as a self-contained binary that can be dropped in anywhere and run";
    homepage = "https://github.com/jthomperoo/simple-proxy";
    changelog = "https://github.com/jthomperoo/simple-proxy/blob/${src.rev}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ devusb ];
    mainProgram = "simple-proxy";
  };
}
