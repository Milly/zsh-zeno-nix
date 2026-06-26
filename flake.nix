{
  description = "Nix flake for zeno.zsh (zsh-zeno)";

  inputs = {
    blueprint = {
      url = "github:numtide/blueprint";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    zeno-src = {
      url = "github:yuki-yano/zeno.zsh";
      flake = false;
    };
  };

  outputs = inputs: inputs.blueprint { inherit inputs; };
}
