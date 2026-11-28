{
  inputs,
  pkgs,
  pname,
  ...
}:
let
  inherit (pkgs) lib;
  src = inputs.zeno-src;
  version =
    let
      baseVersion = "0.0.0";
      # Generate YYYY-MM-DD from lastModifiedDate.
      date = "${builtins.substring 0 4 src.lastModifiedDate}-${
        builtins.substring 4 2 src.lastModifiedDate
      }-${builtins.substring 6 2 src.lastModifiedDate}";
      rev = src.shortRev or "dirty";
    in
    "${baseVersion}-unstable-${date}-${rev}";

  # Remote modules (vendor/) and npm packages (node_modules/), fetched with the
  # committed deno.lock. Regenerate the lock and hash with scripts/update-deno-lock.sh.
  deps = pkgs.stdenvNoCC.mkDerivation {
    pname = "${pname}-deps";
    inherit version src;

    nativeBuildInputs = [
      pkgs.deno
      pkgs.jq
    ];

    buildPhase = ''
      runHook preBuild
      export HOME=$TMPDIR DENO_DIR=$TMPDIR/deno-dir
      cp ${./deno.lock} deno.lock
      jq '. + {vendor: true, lock: {path: "deno.lock", frozen: true}}' deno.json > deno.json.new
      mv deno.json.new deno.json
      deno cache --node-modules-dir=auto --no-check src/cli.ts
      runHook postBuild
    '';

    # Drop deno's internal state files so the hash depends only on fetched content.
    installPhase = ''
      runHook preInstall
      find node_modules/.deno -name .setup-cache.bin -o -name .deno.lock -o -name .initialized | xargs rm -f
      mkdir -p $out
      cp -r vendor node_modules $out/
      runHook postInstall
    '';

    dontFixup = true;
    impureEnvVars = lib.fetchers.proxyImpureEnvVars;
    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-7elJo6JUqewaMGYZ2xQQ1Kx8boobuBLbVCX3IgsnaVw=";
  };

  zsh-zeno = pkgs.stdenvNoCC.mkDerivation {
    inherit pname version src;

    nativeBuildInputs = [ pkgs.jq ];

    dontBuild = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r * $out/
      rm -rf $out/test
      find $out/src -name '*_test.ts' -delete
      cp -r ${deps}/vendor $out/

      # Map zeno's only npm dependency to a local copy, so npm packages imported by
      # TypeScript configs resolve from DENO_DIR with --node-modules-dir=none.
      jq -e '.npm | keys == ["yargs-parser@21.1.1"]' ${./deno.lock} > /dev/null || {
        echo "npm dependencies in deno.lock changed. Update the import map below." >&2
        exit 1
      }
      mkdir -p $out/npm
      cp -rL ${deps}/node_modules/yargs-parser $out/npm/yargs-parser
      jq '. + {
        vendor: true,
        imports: {"npm:yargs-parser@21.1.1": "./npm/yargs-parser/build/lib/index.js"},
        scopes: {"./npm/yargs-parser/": {util: "node:util", path: "node:path", fs: "node:fs"}}
      }' deno.json > $out/deno.json

      grep -rl -- --node-modules-dir=auto $out/bin $out/shells $out/src | while read -r f; do
        substituteInPlace "$f" --replace-fail --node-modules-dir=auto --node-modules-dir=none
      done

      {
        # Load SQLite from nixpkgs. @db/sqlite downloads a prebuilt binary otherwise.
        echo 'export DENO_SQLITE_PATH=''${DENO_SQLITE_PATH:-${lib.getLib pkgs.sqlite}/lib/libsqlite3${pkgs.stdenv.hostPlatform.extensions.sharedLibrary}}'
        # Skip the `deno cache` that zeno-init runs at every startup. The dependencies are prebuilt.
        echo 'export ZENO_DISABLE_EXECUTE_CACHE_COMMAND=''${ZENO_DISABLE_EXECUTE_CACHE_COMMAND-1}'
        cat zeno-bootstrap.zsh
      } > $out/zeno-bootstrap.zsh
      runHook postInstall
    '';

    passthru = {
      inherit deps;
      tests.offline =
        pkgs.runCommand "${pname}-offline-test"
          {
            nativeBuildInputs = [
              pkgs.deno
              pkgs.zsh
            ];
          }
          ''
            export HOME=$TMPDIR DENO_DIR=$TMPDIR/deno-dir NO_COLOR=1 ZENO_HOME=$TMPDIR/zeno
            mkdir -p $ZENO_HOME
            # The probes may exit non-zero. Their output is what the test checks.
            run() { zsh -c "source ${zsh-zeno}/zeno-bootstrap.zsh && zeno --zeno-mode=$1 $2" 2>&1 || true; }
            expect() { echo "$2"; [[ $2 == *"$1"* ]]; }

            expect "--prompt='Snippet> '" "$(run snippet-list)"

            # Reaching the payload check means @db/sqlite loaded.
            expect "historyQuery payload is required" "$(run history-query)"

            cat > $ZENO_HOME/jsr.ts <<'TS'
            import { defineConfig } from "jsr:@yuki-yano/zeno";
            export default defineConfig(() => ({
              completions: [{ name: "t", patterns: ["^t $"], sourceFunction: () => ["from-ts-config"], callbackFunction: ({ selected }) => selected }],
            }));
            TS
            expect "from-ts-config" "$(run completion "--input.lbuffer='t '")"

            # npm packages in configs are fetched into DENO_DIR. The build sandbox has no network
            # on Linux but has it on macOS, so either the result or the fetch error is expected.
            cat > $ZENO_HOME/npm.ts <<'TS'
            import { defineConfig } from "jsr:@yuki-yano/zeno";
            import isNumber from "npm:is-number@7.0.0";
            export default defineConfig(() => ({
              completions: [{ name: "n", patterns: ["^n $"], sourceFunction: () => [`from-npm-''${isNumber(1)}`], callbackFunction: ({ selected }) => selected }],
            }));
            TS
            npm=$(run completion "--input.lbuffer='n '")
            echo "$npm"
            [[ $npm == *from-npm-true* || $npm == *registry.npmjs.org/is-number* ]]

            touch $out
          '';
    };

    meta = {
      description = "Insert snippets and fuzzy-find for zsh, powered by Deno";
      homepage = "https://github.com/yuki-yano/zeno.zsh";
      license = lib.licenses.mit;
    };
  };
in
zsh-zeno
