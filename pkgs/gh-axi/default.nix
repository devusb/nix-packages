{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchPnpmDeps,
  makeWrapper,
  nodejs,
  pnpm_11,
  pnpmConfigHook,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "gh-axi";
  version = "0.1.58";

  src = fetchFromGitHub {
    owner = "kunchenguid";
    repo = "gh-axi";
    tag = "gh-axi-v${finalAttrs.version}";
    hash = "sha256-RyC9pXL5pvrbPHY/nH8yFNRBdB3rR5oyf7DWHl1DhqA=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-2P0ZZjbJY/cUHRWSxVwFqeL862WjTuFxXC/IdelMsXI=";
  };

  nativeBuildInputs = [
    makeWrapper
    nodejs
    pnpm_11
    pnpmConfigHook
  ];

  buildPhase = ''
    runHook preBuild

    pnpm run build

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    CI=true pnpm prune --prod --ignore-scripts
    mkdir -p $out/lib/gh-axi $out/bin
    cp -r dist node_modules package.json $out/lib/gh-axi
    makeWrapper ${lib.getExe nodejs} $out/bin/gh-axi \
      --add-flags $out/lib/gh-axi/dist/bin/gh-axi.js

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version-regex"
      "gh-axi-v(.*)"
    ];
  };

  meta = {
    description = "GitHub CLI wrapper with token-efficient output for agents";
    homepage = "https://github.com/kunchenguid/gh-axi";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ devusb ];
    mainProgram = "gh-axi";
  };
})
