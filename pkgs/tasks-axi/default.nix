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
  pname = "tasks-axi";
  version = "0.2.6";

  src = fetchFromGitHub {
    owner = "kunchenguid";
    repo = "tasks-axi";
    tag = "tasks-axi-v${finalAttrs.version}";
    hash = "sha256-nf6KkZEoJ+BD7PeGat/GVk8FQbuAJ0AHR5XuX+bwlZo=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-eAubA7AAm25Tet0V1bi5dp1MRPniIW6AsQ463/lJEyc=";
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
    mkdir -p $out/lib/tasks-axi $out/bin
    cp -r dist node_modules package.json $out/lib/tasks-axi
    makeWrapper ${lib.getExe nodejs} $out/bin/tasks-axi \
      --add-flags $out/lib/tasks-axi/dist/bin/tasks-axi.js

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version-regex"
      "tasks-axi-v(.*)"
    ];
  };

  meta = {
    description = "Task and backlog manager for agents";
    homepage = "https://github.com/kunchenguid/tasks-axi";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ devusb ];
    mainProgram = "tasks-axi";
  };
})
