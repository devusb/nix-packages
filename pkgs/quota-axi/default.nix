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
  pname = "quota-axi";
  version = "0.1.77";

  src = fetchFromGitHub {
    owner = "kunchenguid";
    repo = "quota-axi";
    tag = "quota-axi-v${finalAttrs.version}";
    hash = "sha256-D1csFdtbK6JQf4rsGEBSAI+/O5Zmn/M5bpqOHWUr454=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-bF/jWUYvC6km+9EypJFpkFsAl1MW9BhU87I7QSYbmZo=";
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
    mkdir -p $out/lib/quota-axi $out/bin
    cp -r dist node_modules package.json $out/lib/quota-axi
    makeWrapper ${lib.getExe nodejs} $out/bin/quota-axi \
      --add-flags $out/lib/quota-axi/dist/bin/quota-axi.js

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version-regex"
      "quota-axi-v(.*)"
    ];
  };

  meta = {
    description = "Quota CLI for agents";
    homepage = "https://github.com/kunchenguid/quota-axi";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ devusb ];
    mainProgram = "quota-axi";
  };
})
