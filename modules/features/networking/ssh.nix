# SSH client configuration
{ lib }:
lib.custom.mkFeature {
  path = [
    "networking"
    "ssh"
  ];

  homeConfig = _cfg: _: {
    programs.ssh = {
      enable = true;

      # optional additional local config
      includes = [ "~/.ssh/config-extra" ];

      # only connect to post-quantum-enabled servers
      settings."*".KexAlgorithms = [
        "mlkem768x25519-sha256"
        "sntrup761x25519-sha512"
        "sntrup761x25519-sha512@openssh.com"
      ];
    };
  };
}
