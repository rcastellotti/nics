{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    hyprscreenshot = {
      url = "github:hyprwm/hyprscreenshot";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dela = {
      url = "git+https://g.rcastellotti.dev/rc/dela?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tma = {
      url = "git+https://g.rcastellotti.dev/rc/tma?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      sops-nix,
      disko,
      dela,
      tma,
      nix-index-database,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        android_sdk.accept_license = true;
      };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          sops
          terraform
          terraform-ls
          hugo
          nixos-anywhere
          wireguard-tools
        ];
      };

      nixosConfigurations = {
        grizzly = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit self;
          };
          modules = [
            {
              nixpkgs.config.allowUnfree = true;
            }
            ./hosts/grizzly/configuration.nix
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            nix-index-database.nixosModules.default
          ];
        };

        polar = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit self;
          };
          modules = [
            {
              nixpkgs.config.allowUnfree = true;
            }
            ./hosts/polar/configuration.nix
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            nix-index-database.nixosModules.default
          ];
        };

        kodiak = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit self dela tma;
          };
          modules = [
            {
              nixpkgs.config.allowUnfree = true;
            }
            ./hosts/kodiak/configuration.nix
            sops-nix.nixosModules.sops
            disko.nixosModules.disko
            dela.nixosModules.default
            tma.nixosModules.default
            home-manager.nixosModules.home-manager
          ];
        };
      };
    };
}
