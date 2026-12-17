{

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

    skwd-wall = {
      url = "github:liixini/skwd-wall/nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs = { nixpkgs, nixpkgs-unstable, ... }@inputs:
    let

      username = "sean";

      # role selects the base module: modules/system/<role>.nix (desktop | server)
      mkHost = { hostname, role ? "desktop" }: nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs username hostname; };
        modules = [
          { nixpkgs.overlays = [
            (final: prev: {
              unstable = import nixpkgs-unstable {
                system = final.stdenv.hostPlatform.system;
                config.allowUnfree = true;
              };
            })
         ];} 
          ./modules/system/${role}.nix
          ./hosts/${hostname}
          { networking.hostName = hostname; }
        ];
      };
    in
    {
      nixosConfigurations = {
        quarziale = mkHost { hostname = "quarziale"; };
        framework = mkHost { hostname = "framework"; };
        vm        = mkHost { hostname = "vm"; };

        # Headless Proxmox/KVM VMs start from the server baseline, e.g.:
        # testvm = mkHost { hostname = "testvm"; role = "server"; };
      };
    };

}
