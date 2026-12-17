{ pkgs }:

{
  packages = with pkgs; [
    # Navigation, source control, and Mason download/extraction prerequisites.
    curl
    fd
    git
    lazygit
    ripgrep
    unzip

    # Runtimes and native build prerequisites, not Mason-managed tools.
    nodejs
    python3
    go
    rustup # Project-selected Rust toolchains provide rustfmt and Clippy.
    # HLS must target the same GHC as the project. Use the default Nixpkgs pair.
    ghc
    cabal-install
    haskell-language-server
    fourmolu
    nil
    nixfmt
    tree-sitter
    gnumake
    pkg-config
    stdenv.cc
  ];
}
