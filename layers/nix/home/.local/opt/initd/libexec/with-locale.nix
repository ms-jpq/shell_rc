pkgs: locale: pkg:
pkgs.symlinkJoin {
  name = pkg.name;
  paths = [ pkg ];
  nativeBuildInputs = [ pkgs.makeWrapper ];
  postBuild = ''
    set -Eeuo pipefail
    wrapProgram "$out/bin/${pkg.pname}" --set LC_ALL "${locale}"
  '';
}
