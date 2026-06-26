{
  inputs,
  pkgs,
  pname,
  ...
}:
let
  src = inputs.zeno-src;
  repoVersion =
    let
      baseVersion = "0.0.0";
      # Generate YYYY-MM-DD from lastModifiedDate.
      date = "${builtins.substring 0 4 src.lastModifiedDate}-${
        builtins.substring 4 2 src.lastModifiedDate
      }-${builtins.substring 6 2 src.lastModifiedDate}";
      rev = src.shortRev or "dirty";
    in
    "${baseVersion}-unstable-${date}-${rev}";
in
pkgs.stdenvNoCC.mkDerivation {
  pname = pname;
  version = repoVersion;
  src = src;

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp -r * $out/
    rm -rf $out/test
  '';
}
