{
  description = "piotr VM: NixOS unstable, Hyprland (UWSM) + SDDM + Home Manager dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # zen-browser is not in nixpkgs; wiki-recommended community flake
    # (0xc000022070/zen-browser-flake), Home Manager module included
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    # rox (native music player) + spotifast (Spotify client): community
    # flakes, packages.<system>.default - commented out for the install
    # (uncomment after the install; Rust builds are heavy)
    rox = {
      url = "github:zealsprince/rox";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spotifast = {
      url = "github:crmne/spotifast";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # qt6ct-kde (KDE-patched qt6ct): NUR module + overlay, qt6 must match
    # Commented out for the install (builds from source, blocks);
    # uncomment after the install.
    ilya-fedin = {
      url = "github:ilya-fedin/nur-repository";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # disko: declarative disk partitioning/formatting (laptop install)
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # dotfiles repo (also a git submodule) exposed as a non-flake input,
    # because flakes do not include submodule contents in the parent source
    dotfiles = {
      url = "github:DabP03/dotfiles";
      flake = false;
    };
    bootvine = {
      url = "git+https://codeberg.org/wvhulle/bootvine";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    {
      nixosConfigurations.laptop = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          inputs.bootvine.nixosModules.default
          ./hosts/laptop/configuration.nix
        ];
      };
    };
}
