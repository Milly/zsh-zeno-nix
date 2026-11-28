# zsh-zeno-nix

Nix flake for [zeno.zsh](https://github.com/yuki-yano/zeno.zsh).

Provides a package and a [Home Manager](https://github.com/nix-community/home-manager) module.
The module installs zeno.zsh into a writable directory under `XDG_DATA_HOME`, because Deno needs to generate `node_modules` in the zeno root.

## Outputs

| Output | Description |
| --- | --- |
| `packages.<system>.zsh-zeno` | zeno.zsh source tree (tests removed) |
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

Do not add `zsh-zeno` to `programs.zsh.plugins`. The module asserts against it.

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
| `programs.zsh-zeno.rootDir` | str | `"zsh-zeno"` | Directory name under `XDG_DATA_HOME`, exported as `ZENO_ROOT` |
| `programs.zsh-zeno.lazyLoadFunction` | str | `""` | Function for lazy loading. If empty, sourced immediately |
| `programs.zsh-zeno.defaultKeybinds` | bool | `true` | Run `zeno-bind-default-keys` |
| `programs.zsh-zeno.denoPackage` | null or package | `pkgs.deno` | Deno package to install. `null` to use one installed elsewhere |
| `programs.zsh-zeno.fzfPackage` | null or package | `pkgs.fzf` | fzf package to install. `null` to use one installed elsewhere |

zeno.zsh itself is configured as usual, e.g. `~/.config/zeno/config.yml`.
See the [zeno.zsh README](https://github.com/yuki-yano/zeno.zsh) for details.

## Development

```sh
nix build '.#zsh-zeno'  # build the package
nix flake update        # update zeno.zsh and other inputs
nix fmt                 # format
nix develop             # shell with deno and jq
```

The package version is `0.0.0-unstable-YYYY-MM-DD-<rev>`, derived from the locked `zeno-src` input.
