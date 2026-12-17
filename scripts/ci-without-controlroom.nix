let
  flake = builtins.getFlake (toString ../.);
  inherit (flake.inputs.nixpkgs) lib;
  system = "x86_64-linux";
  pkgs = flake.inputs.nixpkgs.legacyPackages.${system};
  checks = lib.mapAttrs (
    name: check:
    if lib.hasPrefix "build-" name then
      (flake.nixosConfigurations.${lib.removePrefix "build-" name}.extendModules {
        modules = [
          {
            custom.features.selfhosted.controlroom.enable = lib.mkForce false;
          }
        ];
      }).config.system.build.toplevel
    else
      check
  ) flake.checks.${system};
in
pkgs.linkFarmFromDrvs "ci-without-controlroom" (lib.attrValues checks)
