{ lib }:
let
  homeManagerConfig = inputs: stateVersion: {
    extraSpecialArgs = {
      inherit inputs;
    };
    users.parthiv = {
      imports = [
        inputs.sops-nix.homeManagerModules.sops
        inputs.nix-colors.homeManagerModules.default
        inputs.nixvim.homeModules.nixvim
      ];
      home.stateVersion = stateVersion;
    };
    backupFileExtension = "bak";
  };
in
lib.custom.mkFeature {
  path = [
    "meta"
    "parthiv"
  ];

  systemConfig =
    _cfg:
    {
      config,
      inputs,
      pkgs,
      ...
    }:
    let
      passwordSecretName = "loginPasswords/parthiv";
    in
    {
      # password needs to be generated before users are generated
      sops.secrets."${passwordSecretName}" = {
        neededForUsers = true;
      };

      users.users.parthiv = {
        isNormalUser = true;
        shell = pkgs.bashInteractive;
        hashedPasswordFile = config.sops.secrets."${passwordSecretName}".path;
        extraGroups = [
          "systemd-journal"
          "video"
          "wheel"
        ];
      };

      home-manager = homeManagerConfig inputs config.system.stateVersion;
    };

  darwinConfig =
    _cfg:
    { inputs, pkgs, ... }:
    {
      system.primaryUser = "parthiv";
      users.knownUsers = [ "parthiv" ];
      users.users.parthiv = {
        uid = 501;
        description = "Parthiv Krishna";
        home = "/Users/parthiv";
        isHidden = false;
        shell = pkgs.bashInteractive;
      };

      home-manager = homeManagerConfig inputs "26.11";
    };
}
