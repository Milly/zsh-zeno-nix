{
  description = "Nix flake for zeno.zsh (zsh-zeno)";

  inputs = {
    blueprint = {
      url = "github:numtide/blueprint";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/triplet";
    zeno-src = {
      url = "github:yuki-yano/zeno.zsh";
      flake = false;
    };
  };

  outputs = inputs: inputs.blueprint { inherit inputs; };
}
