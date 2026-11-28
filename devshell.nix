{ pkgs, ... }:
pkgs.mkShellNoCC {
  packages = [
    pkgs.deno
    pkgs.jq
  ];
}
