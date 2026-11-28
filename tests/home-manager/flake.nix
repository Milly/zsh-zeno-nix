{
  description = "Home Manager module tests for zsh-zeno-nix";

  # Run from the repository root: nix flake check ./tests/home-manager
  inputs = {
    zsh-zeno.url = "path:../..";
    nixpkgs.follows = "zsh-zeno/nixpkgs";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      zsh-zeno,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      systems = lib.attrNames zsh-zeno.packages;

      mkHome =
        pkgs: extraModule:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            zsh-zeno.homeModules.default
            {
              home.username = "test";
              home.homeDirectory = "/homeless-shelter";
              home.stateVersion = "25.05";
              programs.zsh.enable = true;
              programs.zsh.history.path = "$HOME/.zsh_history";
              programs.zsh-zeno.enable = true;
            }
            extraModule
          ];
        };

      # Start an interactive zsh with the generated .zshrc inside the build sandbox, which has no network.
      mkCheck =
        pkgs: name: home: script:
        pkgs.runCommand "zsh-zeno-hm-${name}" { } ''
          export HOME=$TMPDIR/home ZDOTDIR=$TMPDIR/home NO_COLOR=1
          export PATH=${home.config.home.path}/bin:$PATH
          mkdir -p $HOME
          cp ${home.config.home-files}/.zshrc $HOME/.zshrc
          ${pkgs.zsh}/bin/zsh -i -c ${lib.escapeShellArg "setopt err_exit
${script}"}
          touch $out
        '';
    in
    {
      checks = lib.genAttrs systems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          plain = mkCheck pkgs "plain" (mkHome pkgs { }) ''
            [[ $ZENO_LOADED == 1 ]]
            [[ $(bindkey " ") == *zeno-auto-snippet* ]]
            [[ $(zeno --zeno-mode=snippet-list 2>&1) == *"Snippet> "* ]]
          '';

          lazy =
            mkCheck pkgs "lazy"
              (mkHome pkgs {
                programs.zsh.initContent = lib.mkBefore "source ${pkgs.zsh-defer}/share/zsh-defer/zsh-defer.plugin.zsh";
                programs.zsh-zeno.lazyLoadFunction = "zsh-defer";
              })
              ''
                [[ $ZENO_BOOTSTRAPPED == 1 ]]
                [[ $(bindkey " ") == *zeno-auto-snippet* ]]
              '';

          no-packages =
            let
              home = mkHome pkgs {
                programs.zsh-zeno.denoPackage = null;
                programs.zsh-zeno.fzfPackage = null;
              };
            in
            pkgs.runCommand "zsh-zeno-hm-no-packages" { } ''
              [[ ! -e ${home.config.home.path}/bin/deno ]]
              [[ ! -e ${home.config.home.path}/bin/fzf ]]
              touch $out
            '';
        }
      );
    };
}
