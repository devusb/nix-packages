{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  stdenv,
  wayland,
  nix-update-script,
}:

rustPlatform.buildRustPackage {
  pname = "extest";
  version = "1.0.5-unstable-2026-12-05";

  src = fetchFromGitHub {
    owner = "Supreeeme";
    repo = "extest";
    rev = "f4455a815faf3b366fff149a9dcf3ff194e0b879";
    hash = "sha256-mFy2fTeQtzzFefeXG88kufwWmGbjoEJ9ZQ/SLoJyjTU=";
  };

  cargoHash = "sha256-u+aOOMej9ZtkKgVAHWfQyQTAiK116DjAeumdzG2Hqzo=";

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    wayland
  ];

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=branch"
    ];
  };

  meta = with lib; {
    description = "X11 XTEST reimplementation primarily for Steam Controller on Wayland";
    homepage = "https://github.com/Supreeeme/extest";
    license = licenses.mit;
    maintainers = with maintainers; [ devusb ];
    mainProgram = "extest";
    platforms = platforms.linux;
  };
}
