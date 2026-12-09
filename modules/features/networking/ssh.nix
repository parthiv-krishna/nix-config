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
      enableDefaultConfig = false;

      # optional additional local config
      includes = [ "~/.ssh/config-extra" ];

      settings."*" = {
        ForwardAgent = false;
        AddKeysToAgent = "no";
        Compression = false;
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "no";
        ControlPath = "~/.ssh/master-%r@%n:%p";
        ControlPersist = "no";

        # only connect to post-quantum-enabled servers
        KexAlgorithms = [
          "mlkem768x25519-sha256"
          "sntrup761x25519-sha512"
          "sntrup761x25519-sha512@openssh.com"
        ];
      };
    };
  };
}
