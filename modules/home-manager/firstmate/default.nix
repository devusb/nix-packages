{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  settingsFormat = pkgs.formats.json { };
  cfg = config.programs.firstmate;

  seed = pkgs.linkFarm "firstmate-seed" (
    lib.mapAttrs' (
      name: text: lib.nameValuePair "config/${name}" (pkgs.writeText "firstmate-${name}" text)
    ) cfg.initialConfig
    // lib.optionalAttrs (cfg.initialClaudeSettings != { }) {
      ".claude/settings.local.json" =
        settingsFormat.generate "firstmate-claude-settings.json" cfg.initialClaudeSettings;
    }
  );

  fm = pkgs.writeShellApplication {
    name = "fm";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.git
    ];
    runtimeEnv = {
      FIRSTMATE_DIR = cfg.directory;
      FIRSTMATE_SEED = seed;
    };
    text = builtins.readFile ./fm.sh;
  };
in
{
  options.programs.firstmate = {
    enable = mkEnableOption ''
      firstmate, run with {command}`fm` from its own git checkout.
      Claude Code, git and a supported terminal multiplexer such as herdr or tmux
      must be installed separately
    '';

    directory = mkOption {
      type = types.str;
      default = "${config.xdg.dataHome}/firstmate";
      defaultText = literalExpression ''"''${config.xdg.dataHome}/firstmate"'';
      description = ''
        Absolute path of the firstmate checkout. {command}`fm` creates it the
        first time it runs. Settings, notes and project clones are kept inside it.
      '';
    };

    initialConfig = mkOption {
      type = types.attrsOf types.lines;
      default = { };
      example = literalExpression ''
        {
          claude-permission-mode = "auto";
        }
      '';
      description = ''
        Files written to {file}`config` in the checkout when {command}`fm`
        creates it. An existing checkout is not changed.
      '';
    };

    initialClaudeSettings = mkOption {
      type = settingsFormat.type;
      default = { };
      description = ''
        Settings written to {file}`.claude/settings.local.json` in the checkout
        when {command}`fm` creates it. An existing checkout is not changed.
      '';
    };
  };

  config = mkIf cfg.enable {
    home.packages = [
      fm
      pkgs.chrome-devtools-axi
      pkgs.gh
      pkgs.gh-axi
      pkgs.jq
      pkgs.lsof
      pkgs.no-mistakes
      pkgs.nodejs
      pkgs.python3
      pkgs.quota-axi
      pkgs.tasks-axi
      pkgs.treehouse
    ];
  };
}
