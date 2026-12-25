{
  lib,
  clangStdenv,
  fetchFromGitHub,
  fetchurl,
  nix-update-script,
  _experimental-update-script-combinators,
  cmake,
  ninja,
  python3,
  makeWrapper,
  sdl3,
  requireFile,
  baserom ? requireFile {
    name = "swtrilgy.zip";
    url = "https://github.com/snicolast/StarWarsTrilogyNative";
    hash = "sha256-y1LsxGgF9NVhsEPOgNx1LGWBjqe8gPVvg6e56cYdr+Y=";
    message = ''
      swtrilgy.zip not found in the store. Acquire a Rev. A Star Wars Trilogy
      ROM set that includes epr-21119.ic8 and run:

        nix-store --add-fixed sha256 swtrilgy.zip
    '';
  },
}:

let
  deps = lib.mapAttrs (
    _: dep:
    dep
    // {
      src = fetchurl {
        name = dep.file;
        inherit (dep) urls hash;
      };
    }
  ) (lib.importJSON ./deps.json);

in
clangStdenv.mkDerivation (finalAttrs: {
  pname = "star-wars-trilogy-native";
  version = "0-unstable-2026-12-22";

  src = fetchFromGitHub {
    owner = "snicolast";
    repo = "StarWarsTrilogyNative";
    rev = "907278f4515197a548e77cf73aa0613c855ea6a9";
    hash = "sha256-Q9xjeBmT/Qph+G3GK91jiS0vQWMTzezey8zERUlni/M=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    python3
    makeWrapper
  ];

  buildInputs = [ sdl3 ];

  cmakeFlags = [
    (lib.cmakeFeature "CMAKE_BUILD_TYPE" "Release")
  ];

  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail 'FetchContent_MakeAvailable(SDL3)' 'find_package(SDL3 REQUIRED CONFIG)' \
      --replace-fail 'SDL3::SDL3-static' 'SDL3::SDL3'

    mkdir -p third_party/downloads
    ${lib.concatMapStrings (dep: ''
      cp ${dep.src} third_party/downloads/${dep.file}
    '') (lib.attrValues deps)}
  '';

  preConfigure = ''
    python3 tools/romtool.py ${baserom} data
    python3 tools/recomp.py data/crom.bin build/gen
  '';

  doCheck = true;

  passthru.updateScript = _experimental-update-script-combinators.sequence [
    (nix-update-script {
      extraArgs = [
        "--flake"
        "--version=branch"
      ];
    })
    ./update.sh
  ];

  installPhase = ''
    runHook preInstall

    share=$out/share/star-wars-trilogy-native
    install -Dm755 StarWarsTrilogy $share/StarWarsTrilogy
    cp -r ../data ../res $share/
    mkdir -p $share/third_party
    cp -r ../third_party/fonts $share/third_party/

    makeWrapper $share/StarWarsTrilogy $out/bin/StarWarsTrilogy \
      --run 'dir="''${XDG_DATA_HOME:-$HOME/.local/share}/StarWarsTrilogy"' \
      --run 'mkdir -p "$dir/data" "$dir/third_party"' \
      --run "ln -sfn $share/res \"\$dir/res\"" \
      --run "ln -sfn $share/third_party/fonts \"\$dir/third_party/fonts\"" \
      --run "for f in $share/data/*; do ln -sf \"\$f\" \"\$dir/data/\"; done" \
      --run 'cd "$dir"'

    runHook postInstall
  '';

  meta = {
    homepage = "https://github.com/snicolast/StarWarsTrilogyNative";
    description = "Native recompilation of the Star Wars Trilogy Arcade game, built from your own ROM";
    mainProgram = "StarWarsTrilogy";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    license = lib.licenses.unfree;
  };
})
