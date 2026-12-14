{
  latest ?
    let
      json = builtins.fetchurl "https://channels.nixos.org/flake-registry.json";
      registry = builtins.fromJSON (builtins.readFile json);
      refs = map (entry: entry.from.ref or "") registry.flakes;
      releases = builtins.filter (ref: builtins.match "nixos-[0-9][0-9][.][0-9][0-9]" ref != null) refs;
    in
    builtins.head (builtins.sort (a: b: a > b) releases),
  channel ?
    name: import (builtins.fetchTarball "https://channels.nixos.org/${name}/nixexprs.tar.xz") { },
}:
{
  inherit channel;
  stable = channel latest;
  unstable = channel "nixpkgs-unstable";
}
