#!/usr/bin/env bash
# Regenerate packages/zsh-zeno/deno.lock for the locked zeno-src and refresh the deps hash.
# Run after `nix flake update zeno-src`.
set -euo pipefail

cd "$(dirname "$0")/.."

# Re-run inside the dev shell for deno, jq, and GNU tools.
if [[ -z ${IN_NIX_SHELL-} ]]; then
  exec nix develop -c bash scripts/update-deno-lock.sh "$@"
fi

pkg_dir=packages/zsh-zeno
src=$(nix eval --raw .#zsh-zeno.src)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp -r "$src"/. "$work/src"
chmod -R u+w "$work/src"
(
  cd "$work/src"
  jq '. + {lock: {path: "deno.lock"}}' deno.json > deno.json.new
  mv deno.json.new deno.json
  DENO_DIR="$work/deno-dir" deno cache --node-modules-dir=auto --no-check src/cli.ts
)
cp "$work/src/deno.lock" "$pkg_dir/deno.lock"

# Rewrite through a redirect to keep the file mode.
set_hash() {
  local f=$pkg_dir/default.nix
  sed -E "s#outputHash = \"sha256-[A-Za-z0-9+/=]*\";#outputHash = \"$1\";#" "$f" > "$work/default.nix"
  cat "$work/default.nix" > "$f"
}

# Build with a dummy hash and take the real one from the mismatch error.
set_hash sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
log=$(nix build --no-link .#zsh-zeno.deps 2>&1 || true)
hash=$(grep -oE 'got: +sha256-[A-Za-z0-9+/=]+' <<<"$log" | grep -oE 'sha256-.*' || true)
if [[ -z $hash ]]; then
  echo "$log" >&2
  echo "failed to get the deps hash" >&2
  exit 1
fi
set_hash "$hash"

echo "deno.lock and deps hash updated: $hash"
