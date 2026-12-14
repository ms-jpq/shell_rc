let
  inherit (import ./layers/nix/home/.local/opt/initd/libexec/channels.nix { }) stable unstable;
in
stable.mkShellNoCC {
  packages = with stable; [
    bash
    clojure
    coreutils
    curl
    findutils
    flock
    gawk
    getopt
    git
    gnugrep
    gnumake
    gnused
    jq
    libarchive
    moreutils
    nodejs
    openssh
    python3
    rsync
    unstable.neovim
  ];
}
