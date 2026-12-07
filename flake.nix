{
  description = "Homelab container images";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      forLinux = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
      borgmatic = forLinux (
        system: import ./borgmatic/image.nix { pkgs = nixpkgs.legacyPackages.${system}; }
      );
    in
    {
      packages = forLinux (system: {
        borgmatic-image = borgmatic.${system}.image;
      });
      apps = forLinux (system: {
        smoke-test = {
          type = "app";
          program = nixpkgs.lib.getExe borgmatic.${system}.smokeTest;
          meta.description = "Build, load, and smoke-test the borgmatic image";
        };
      });
      formatter = forLinux (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
