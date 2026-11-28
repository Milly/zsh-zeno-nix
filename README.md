# zsh-zeno-nix

Nix flake for [zeno.zsh](https://github.com/yuki-yano/zeno.zsh).

Provides a package and a [Home Manager](https://github.com/nix-community/home-manager) module.
The package includes zeno.zsh's Deno dependencies and loads SQLite from nixpkgs, so zeno.zsh runs from the Nix store without network access.

## Outputs

| Output | Description |
| --- | --- |
| `packages.<system>.zsh-zeno` | zeno.zsh with prefetched Deno dependencies |
| `packages.<system>.default` | Alias of `zsh-zeno` |
| `homeModules.default` | Home Manager module (`programs.zsh-zeno`) |

## Usage

Add the flake to your inputs and import the Home Manager module.

```nix
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    zsh-zeno = {
      url = "github:Milly/zsh-zeno-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

```nix
{ inputs, ... }:
{
  imports = [ inputs.zsh-zeno.homeModules.default ];

  programs.zsh.enable = true;
  programs.zsh-zeno.enable = true;
}
```

### Lazy loading

Set `lazyLoadFunction` to defer loading, e.g. with [zsh-defer](https://github.com/romkatv/zsh-defer).
The function must be available before the zeno init code in `programs.zsh.initContent`.

```nix
programs.zsh-zeno = {
  enable = true;
  lazyLoadFunction = "zsh-defer";
};
```

## Options

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `programs.zsh-zeno.enable` | bool | `false` | Enable zeno.zsh |
| `programs.zsh-zeno.package` | package | this flake's `zsh-zeno` | zeno.zsh package to use |
| `programs.zsh-zeno.lazyLoadFunction` | null or non-empty str | `null` | Function for lazy loading. If null, sourced immediately |
| `programs.zsh-zeno.defaultKeybinds` | bool | `true` | Run `zeno-bind-default-keys` |
| `programs.zsh-zeno.denoPackage` | null or package | `pkgs.deno` | Deno package to install. `null` to use one installed elsewhere |
| `programs.zsh-zeno.fzfPackage` | null or package | `pkgs.fzf` | fzf package to install. `null` to use one installed elsewhere |

zeno.zsh itself is configured as usual, e.g. `~/.config/zeno/config.yml`.
See the [zeno.zsh README](https://github.com/yuki-yano/zeno.zsh) for details.
In a TypeScript config, `jsr:@yuki-yano/zeno` resolves to the bundled zeno.
Other modules it imports, such as `npm:` packages used in `callbackFunction`, are fetched into `DENO_DIR` on first use and work offline afterwards.

### Upgrading from `rootDir`

The `rootDir` option is removed. Delete it from your configuration, then delete the old directory, `~/.local/share/zsh-zeno` by default.

## Development

```sh
nix build '.#zsh-zeno'                # build the package
nix flake check                       # build and run the offline test
nix flake check ./tests/home-manager  # test the Home Manager module
nix flake update                      # update zeno.zsh and other inputs
scripts/update-deno-lock.sh           # regenerate deno.lock and the deps hash
nix fmt                               # format
nix develop                           # shell with deno and jq
```

Run `scripts/update-deno-lock.sh` after updating `zeno-src`.
It regenerates `packages/zsh-zeno/deno.lock` and updates `outputHash` of the deps derivation.

The package version is `0.0.0-unstable-YYYY-MM-DD-<rev>`, derived from the locked `zeno-src` input.

## License

MIT. See [LICENSE](LICENSE).
