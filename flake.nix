{

  # ---------- FLEET VERSION POLICY ----------
  # There is deliberately NO second version number in this file. The
  # baseline every host uses (system.stateVersion via
  # modules/system/common.nix, home.stateVersion via
  # modules/system/desktop.nix) is derived from the locked nixpkgs itself:
  # see the `release` binding inside `outputs`. That means the channel
  # string below is the single thing to change on a bump, and the baseline
  # cannot be left behind by mistake.
  #
  # Bumping a release:
  #   1. change the nixpkgs branch below (and the home-manager branch,
  #      which is a separate release train that happens to move with it)
  #   2. nix flake update
  #   3. read the release notes for EVERY version crossed, then rebuild
  #      every host
  # Step 3 is the one that cannot be mechanised: raising the baseline flips
  # migration-gated module defaults, and some of those pick package
  # versions (PostgreSQL's default major, for instance). A host that must
  # stay on an older baseline declares `system.stateVersion = "YY.MM";` in
  # its own hosts/<name>/default.nix, which overrides the derived default.

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    #nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    serpantinum.url = "github:ilyamiro/serpantinum";
    dms.url = "github:duxlabs-dev/dux-shell/stable";
    dms-plugin-registry.url = "github:duxlabs-dev/dux-plugin-registry";
  };

  outputs = { nixpkgs, nixpkgs-unstable, ... }@inputs:
    let

      username = "sean";

      # The fleet baseline: read straight off the locked nixpkgs
      # (e.g. "26.11"), so it always agrees with the channel the hosts are
      # actually built from. Threaded into every module through
      # specialArgs; see modules/system/common.nix for the override hatch.
      release = nixpkgs.lib.trivial.release;

      mkHost = hostname: nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs username hostname release; };
        modules = [
          { nixpkgs.overlays = [
            (final: prev: {
              unstable = import nixpkgs-unstable {
                system = final.stdenv.hostPlatform.system;
                config.allowUnfree = true;
              };
            })
         ];} 
          ./hosts/${hostname}
          { networking.hostName = hostname; }
        ];
      };
    in
    {
      nixosConfigurations = {
        quarziale = mkHost "quarziale";
        framework = mkHost "framework";
      };
    };
    
}
