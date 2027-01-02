# Packaging derived from xaltsc/jellyfin-desktop
{
  lib,
  stdenv,
  symlinkJoin,
  cef-binary,
  fetchFromGitHub,
  fetchpatch,
  rustPlatform,
  pkg-config,
  wrapGAppsHook4,
  writers,
  libGL,
  aws-lc,
  ffmpeg,
  libxkbcommon,
  libxcb,
  mpv-unwrapped,
  nix-update-script,
}:
let
  cef' =
    (cef-binary.override {
      version = "158.0.6";
      gitRevision = "23f1736";
      chromiumVersion = "158.0.8127.89";
      srcHashes = {
        aarch64-linux = "sha256-5fgXik+lk1Wg+25zCebnAoNSrEZTzJ63iGqUeUHgQ8E=";
        x86_64-linux = "sha256-wLrHLPC8FeSZQNXll2jGyD9aC4g+euAbAlvzu2lj2wc=";
      };
    }).overrideAttrs
      (old: {
        # CEF 154+ no longer ships libEGL.so or libGLESv2.so
        installPhase = lib.concatStringsSep "\n" (
          lib.filter (line: !(lib.hasInfix "libEGL.so" line || lib.hasInfix "libGLESv2.so" line)) (
            lib.splitString "\n" old.installPhase
          )
        );
      });

  cefArchive = writers.writeJSON "archive.json" {
    type = "minimal";
    name = baseNameOf cef'.src.url;
    sha1 = "";
  };

  # CEF resolves icudtl.dat from the realpath of libcef.so, so Release and
  # Resources are copied into one directory rather than symlinked
  cef-lib = stdenv.mkDerivation {
    pname = "cef-lib";
    inherit (cef') version;
    dontUnpack = true;
    stripDebugList = [ "." ];
    installPhase = ''
      mkdir -p $out
      cp -r ${cef'}/Release/* $out/
      cp -r ${cef'}/Resources/* $out/
      cp -r ${cef'}/include $out/
      cp ${cefArchive} $out/archive.json
    '';
  };
  # xtask's --external-mpv expects one prefix with both lib/ and include/
  mpv-external-prefix = symlinkJoin {
    pname = "mpv-external-prefix";
    inherit (mpv-unwrapped) version;
    paths = [
      (lib.getDev mpv-unwrapped)
      (lib.getLib mpv-unwrapped)
    ];
  };
in
rustPlatform.buildRustPackage {
  pname = "jellium-desktop";
  version = "0-unstable-2026-12-29";

  src = fetchFromGitHub {
    owner = "andrewrabert";
    repo = "jellium-desktop";
    rev = "f1c05fde646d9a091ecc47552a4b527958719acc";
    hash = "sha256-890yXQik3zGIyi+aa9fRwEAuCem/OVMCrxuD+0uwUXE=";
  };

  patches = [
    (fetchpatch {
      name = "screensaver-idle-inhibit.patch";
      url = "https://github.com/devusb/jellium-desktop/commit/09f8bf4636532ddd1135d831889cd20b3b57ddb6.patch";
      hash = "sha256-OFOd3JwZW7virIK14fqehMZYAZCKHUoa7s1zm1wEq4g=";
    })
  ];

  cargoRoot = "src";
  cargoHash = "sha256-J5+E9VlU3wUufBFlKtDEP4ctOUSCrKXg+1jF0WZomAQ=";

  strictDeps = true;

  nativeBuildInputs = [
    wrapGAppsHook4
    rustPlatform.bindgenHook
    pkg-config
  ];

  buildInputs = [
    aws-lc
    libxcb
    libxkbcommon
    ffmpeg
  ];

  buildPhase = ''
    runHook preBuild
    cargo xtask build \
      --cef-path ${cef-lib} \
      --external-mpv ${mpv-external-prefix} \
      --out build/
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 build/jellium-desktop $out/bin/jellium-desktop

    install -Dm644 resources/linux/net.nullsum.JelliumDesktop.desktop \
      $out/share/applications/net.nullsum.JelliumDesktop.desktop
    install -Dm644 resources/linux/net.nullsum.JelliumDesktop.metainfo.xml \
      $out/share/metainfo/net.nullsum.JelliumDesktop.metainfo.xml
    install -Dm644 resources/linux/net.nullsum.JelliumDesktop.svg \
      $out/share/icons/hicolor/scalable/apps/net.nullsum.JelliumDesktop.svg

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ libGL ]}"
    )
  '';

  doCheck = false;

  # jellium links libcef at runtime; a cef-binary that does not match the `cef`
  # crate ABI builds cleanly but aborts on startup
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/jellium-desktop" --version | grep -F "CEF ${cef'.version}"
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=branch"
    ];
  };

  meta = {
    description = "Unofficial Jellyfin desktop client built on CEF and mpv";
    homepage = "https://github.com/andrewrabert/jellium-desktop";
    license = lib.licenses.gpl2Only;
    mainProgram = "jellium-desktop";
    maintainers = with lib.maintainers; [ devusb ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
