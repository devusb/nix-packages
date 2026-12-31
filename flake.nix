{
  description = "devusb packages and modules";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable-small";
    deckbd = {
      url = "github:Ninlives/deckbd";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix.url = "github:numtide/treefmt-nix";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      flake-parts,
      treefmt-nix,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {

      imports = [
        treefmt-nix.flakeModule
      ];

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      perSystem =
        {
          self',
          pkgs,
          lib,
          system,
          ...
        }:
        {
          _module.args.pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [ self.overlays.default ];
          };

          treefmt = {
            programs.nixfmt.enable = true;
            programs.nixfmt.package = pkgs.nixfmt-rfc-style;
            programs.yamlfmt.enable = true;
            programs.mdformat.enable = true;
            settings.excludes = [
              ".editorconfig"
              ".gitignore"
              "flake.lock"
              "*.h"
              "*.json"
            ];
          };

          legacyPackages = pkgs;
          packages = lib.getAttrs (builtins.attrNames (import ./overlay.nix { } { })) pkgs;

          checks =
            let
              blacklistPackages = {
                "aarch64-darwin" = [
                  "am2rlauncher"
                  "quakejs"
                  "igb"
                  "starship-sf64"
                  "Starship"
                  "dreamm"
                  "extest"
                  "battleship"
                  "openjkdf2"
                  "openjkdf2-gles"
                  "reversepuck"
                  "usbeehive"
                  "jellium-desktop"
                  "yodecomp"
                  "star-wars-trilogy-native"
                ];
                "x86_64-linux" = [
                  "message-bridge"
                ];
                "aarch64-linux" = [
                  "am2rlauncher"
                  "message-bridge"
                ];
              };
              blacklistTests = {
                "aarch64-linux" = [
                  "deckbd"
                  "heb-mcp"
                ];
              };
              packages = lib.mapAttrs' (n: lib.nameValuePair "package-${n}") (
                lib.filterAttrs (n: _v: !(builtins.elem n blacklistPackages.${system})) self'.packages
              );
              nixosTests = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (
                lib.mapAttrs'
                  (
                    n: testFn:
                    lib.nameValuePair "nixos-${n}" (testFn {
                      inherit pkgs;
                      self = self;
                    })
                  )
                  (
                    lib.filterAttrs (n: _v: !(builtins.elem n (blacklistTests.${system} or [ ])))
                      (import ./modules/nixos { inherit inputs self; }).tests
                  )
              );
            in
            packages // nixosTests;
        };

      flake = {
        overlays = {
          default = import ./overlay.nix;
        };

        nixosModules = import ./modules/nixos { inherit inputs self; };
        darwinModules = import ./modules/darwin { inherit inputs self; };
        homeManagerModules = import ./modules/home-manager { inherit inputs self; };
      };

    };
}
