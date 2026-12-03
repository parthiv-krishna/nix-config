{ lib }:
lib.custom.mkFeature {
  path = [
    "networking"
    "sshd"
  ];

  systemConfig = _cfg: _: {
    services.openssh = {
      enable = true;
      # require public-key auth
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "prohibit-password";

        # postquantum crypto
        KexAlgorithms = [
          "mlkem768x25519-sha256"
          "sntrup761x25519-sha512"
          "sntrup761x25519-sha512@openssh.com"
        ];
      };
      openFirewall = true;
    };

    # persist SSH host keys
    environment.persistence."/persist/system" = {
      files = [
        "/etc/ssh/ssh_host_ed25519_key"
        "/etc/ssh/ssh_host_ed25519_key.pub"
        "/etc/ssh/ssh_host_rsa_key"
        "/etc/ssh/ssh_host_rsa_key.pub"
      ];
    };
  };
}
