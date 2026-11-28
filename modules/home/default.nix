{ flake, ... }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.zsh-zeno;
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
    package = lib.mkOption {
      type = lib.types.package;
      default = flake.packages.${pkgs.stdenv.hostPlatform.system}.zsh-zeno;
      defaultText = lib.literalExpression "inputs.zsh-zeno.packages.\${pkgs.stdenv.hostPlatform.system}.zsh-zeno";
      description = "The zeno.zsh package to use.";
    };
    lazyLoadFunction = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "zsh-defer";
      description = "Function for lazy loading. If null, zeno.zsh is sourced immediately.";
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
      export ZENO_ROOT=${cfg.package}
      ${
        if cfg.lazyLoadFunction != null then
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
