{ flake, ... }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.zsh-zeno;
  zenoPkg = flake.packages.${pkgs.stdenv.hostPlatform.system}.zsh-zeno;
in
{
  imports = [
    (lib.mkRemovedOptionModule [ "programs" "zsh-zeno" "rootDir" ] ''
      zeno.zsh now runs from the Nix store with prebuilt dependencies.
      You can delete the old directory under XDG_DATA_HOME.
    '')
  ];

  options.programs.zsh-zeno = {
    enable = lib.mkEnableOption "zeno.zsh plugin";
    lazyLoadFunction = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Function for lazy loading (e.g., 'zsh-defer'). If empty, sourced immediately.";
    };
    defaultKeybinds = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable default keybinds provided.";
    };
    denoPackage = lib.mkPackageOption pkgs "deno" {
      nullable = true;
      extraDescription = "Set to null to use a deno installed elsewhere.";
    };
    fzfPackage = lib.mkPackageOption pkgs "fzf" {
      nullable = true;
      extraDescription = "Set to null to use an fzf installed elsewhere, e.g. by `programs.fzf`.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = lib.filter (p: p != null) [
      cfg.denoPackage
      cfg.fzfPackage
    ];

    programs.zsh.initContent = ''
      # zsh-zeno
      # Override a ZENO_ROOT left in the environment by an older generation.
      export ZENO_ROOT=${zenoPkg}
      ${
        if cfg.lazyLoadFunction != "" then
          ''
            source "$ZENO_ROOT/zeno-bootstrap.zsh"
            ${lib.optionalString (cfg.defaultKeybinds) "zeno-bind-default-keys --lazy"}
            ${cfg.lazyLoadFunction} zeno-preload
          ''
        else
          ''
            source "$ZENO_ROOT/zeno.zsh"
            ${lib.optionalString (cfg.defaultKeybinds) "zeno-bind-default-keys"}
          ''
      }
    '';
  };
}
