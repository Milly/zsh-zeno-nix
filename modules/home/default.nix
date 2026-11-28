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
  hasZshZenoInPlugins = lib.any (p: p.name == "zsh-zeno") config.programs.zsh.plugins;
in
{
  options.programs.zsh-zeno = {
    enable = lib.mkEnableOption "zeno.zsh plugin";
    rootDir = lib.mkOption {
      type = lib.types.str;
      default = "zsh-zeno";
      description = "Writable root directory name under XDG_DATA_HOME. Required for deno to generate node_modules.";
    };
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
    # Throw a build error if the user configured it incorrectly
    assertions = [
      {
        assertion = !hasZshZenoInPlugins;
        message = ''
          zsh-zeno: Do not add 'zsh-zeno' to `programs.zsh.plugins`.
          This plugin requires a writable root directory to generate node_modules via Deno.
          Please use `programs.zsh-zeno.enable = true;` instead.
        '';
      }
    ];

    home.packages = lib.filter (p: p != null) [
      cfg.denoPackage
      cfg.fzfPackage
    ];

    home.sessionVariables = {
      ZENO_ROOT = "${config.xdg.dataHome}/${cfg.rootDir}";
    };

    xdg.dataFile."${cfg.rootDir}" = {
      source = zenoPkg;
      recursive = true; # Creates directories as real paths, files as symlinks
    };

    programs.zsh.initContent = ''
      # zsh-zeno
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
