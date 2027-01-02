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
  pname = "chrome-devtools-axi";
  version = "0.1.46";

  src = fetchFromGitHub {
    owner = "kunchenguid";
    repo = "chrome-devtools-axi";
    tag = "chrome-devtools-axi-v${finalAttrs.version}";
    hash = "sha256-XMeloUNC98VipLyjRTjaXLMXRyhmHgJ/d/mA/v5x9Ss=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-U1aU9Dzij/RHsbNSjIi5TEgdbi4qJwA5XTL1W121+3g=";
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
    mkdir -p $out/lib/chrome-devtools-axi $out/bin
    cp -r dist node_modules package.json $out/lib/chrome-devtools-axi
    makeWrapper ${lib.getExe nodejs} $out/bin/chrome-devtools-axi \
      --add-flags $out/lib/chrome-devtools-axi/dist/bin/chrome-devtools-axi.js

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version-regex"
      "chrome-devtools-axi-v(.*)"
    ];
  };

  meta = {
    description = "Chrome DevTools CLI for agents";
    homepage = "https://github.com/kunchenguid/chrome-devtools-axi";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ devusb ];
    mainProgram = "chrome-devtools-axi";
  };
})
