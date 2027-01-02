{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  udev,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "usbeehive";
  version = "0.15.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "abrauchli";
    repo = "usbeehive";
    tag = "v${finalAttrs.version}";
    hash = "sha256-3vG081u9q3pM/k2sFyvIeJTfvHc/zc30GvyaDu6PMuY=";
  };

  cargoHash = "sha256-mc1yBfZiVEB00f2oCjvtR94ett/5dK8Rdkib+BciURk=";

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = [
    udev
  ];

  checkFlags = [
    # requires /sys
    "--skip=sysfs::reader::tests::only_the_linux_handle_is_live"
  ];

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--flake" ];
  };

  meta = {
    description = "Tells you what each USB cable / device on Linux can actually do. Rust port of WhatCable; previously published as `whatcable";
    homepage = "https://github.com/abrauchli/usbeehive";
    changelog = "https://github.com/abrauchli/usbeehive/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ devusb ];
    mainProgram = "usbeehive";
    platforms = lib.platforms.linux;
  };
})
