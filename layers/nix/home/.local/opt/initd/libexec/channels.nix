{ }:
let
  importChannel =
    config: name:
    let
      nixpkgs = builtins.fetchTarball "https://channels.nixos.org/${name}/nixexprs.tar.xz";
    in
    import nixpkgs { inherit config; };
  latest =
    let
      json = builtins.fetchurl "https://channels.nixos.org/flake-registry.json";
      registry = builtins.fromJSON (builtins.readFile json);
      refs = map (entry: entry.from.ref or "") registry.flakes;
      releases = builtins.filter (ref: builtins.match "nixos-[0-9][0-9][.][0-9][0-9]" ref != null) refs;
    in
    builtins.head (builtins.sort (a: b: a > b) releases);
  channels = config: {
    stable = importChannel config latest;
    unstable = importChannel config "nixpkgs-unstable";
  };
in
{
  inherit (channels { }) stable unstable;
  unfree = channels { allowUnfree = true; };
}
