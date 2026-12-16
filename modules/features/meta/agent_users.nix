{ lib }:
lib.custom.mkFeature {
  path = [
    "meta"
    "agent_users"
  ];

  extraOptions = {
    configureForgejo = lib.mkEnableOption "Git identity and dedicated Forgejo credentials for agent users";

    users = lib.mkOption {
      default = { };
      description = "Agent users to create on NixOS";
      example = {
        public.groups = [ "systemd-journal" ];
      };
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            groups = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              description = "Supplementary groups for this agent user.";
            };
          };
        }
      );
    };
  };

  systemConfig =
    cfg:
    { config, pkgs, ... }:
    let
      forgejoHost = lib.custom.mkPublicFqdn config.constants "git";
      forgejoSshPort = config.services.forgejo.settings.server.SSH_PORT or 2222;
      gitIdentity = config.home-manager.users.parthiv.programs.git.settings.user;
    in
    {
      users.users = lib.mapAttrs' (
        name: user:
        lib.nameValuePair "agent-${name}" {
          isNormalUser = true;
          hashedPassword = "!";
          shell = pkgs.bashInteractive;
          extraGroups = user.groups;
          packages =
            with pkgs;
            [
              coreutils
              curl
              diffutils
              fd
              file
              findutils
              gcc
              git
              gnumake
              gnugrep
              gnused
              gnutar
              gzip
              jq
              nodejs
              openssh
              patch
              pkg-config
              python3
              ripgrep
              tree
              unzip
              wget
              which
              zip
            ]
            ++ lib.optional cfg.configureForgejo pkgs.forgejo-cli;
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGz1tqNORczwdaYeC2+NGjUXYVGKBJ18KfHfQ3/V+c+2 controlroom@controlroom.sub0.net"
          ];
        }
      ) cfg.users;

      sops = lib.mkIf cfg.configureForgejo {
        secrets = lib.mkMerge (
          lib.mapAttrsToList (name: _: {
            "sshKeys/agent-${name}" = {
              owner = "agent-${name}";
              mode = "0400";
            };
            "forgejo-cli/tokens/agent-${name}" = {
              owner = "agent-${name}";
              mode = "0400";
            };
          }) cfg.users
        );

        # Only placeholders enter the store; SOPS renders tokens at activation.
        templates = lib.mapAttrs' (
          name: _:
          lib.nameValuePair "agent-${name}-forgejo" {
            owner = "agent-${name}";
            mode = "0400";
            content = builtins.toJSON {
              hosts.${forgejoHost} = {
                type = "Application";
                token = config.sops.placeholder."forgejo-cli/tokens/agent-${name}";
              };
              aliases = { };
              default_ssh = [ forgejoHost ];
            };
          }
        ) cfg.users;
      };

      home-manager.users = lib.mapAttrs' (
        name: _:
        lib.nameValuePair "agent-${name}" (
          {
            config,
            osConfig,
            lib,
            ...
          }:
          {
            home = {
              stateVersion = "26.11";
              file = lib.mkIf cfg.configureForgejo {
                ".ssh/id_ed25519" = {
                  source = config.lib.file.mkOutOfStoreSymlink osConfig.sops.secrets."sshKeys/agent-${name}".path;
                  onChange = ''run chmod 0700 "$HOME/.ssh"'';
                };
              };

              # Git now lives in ~/.config/git/config. Remove only our old link,
              # which would otherwise override the Home Manager configuration.
              activation.removeLegacyGitConfig = lib.mkIf cfg.configureForgejo (
                lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                  if [[ -L "$HOME/.gitconfig" && "$(readlink "$HOME/.gitconfig")" == /nix/store/*-agent-gitconfig ]]; then
                    run rm -- "$HOME/.gitconfig"
                  fi
                ''
              );
            };

            programs.git = lib.mkIf cfg.configureForgejo {
              enable = true;
              settings = {
                user = { inherit (gitIdentity) name email; };
                push = {
                  default = "current";
                  autoSetupRemote = true;
                };
                # Use SSH even for HTTPS clone URLs returned by the API.
                url."ssh://git@${forgejoHost}:${toString forgejoSshPort}/".insteadOf = "https://${forgejoHost}/";
              };
            };

            xdg.dataFile = lib.mkIf cfg.configureForgejo {
              "forgejo-cli/keys.json".source =
                config.lib.file.mkOutOfStoreSymlink
                  osConfig.sops.templates."agent-${name}-forgejo".path;
            };

          }
        )
      ) cfg.users;

      environment.persistence."/persist" = lib.mkIf config.custom.features.meta.impermanence.enable {
        hideMounts = true;
        directories = lib.mapAttrsToList (name: _: {
          directory = "/home/agent-${name}";
          user = "agent-${name}";
          group = config.users.users."agent-${name}".group;
          mode = "0700";
        }) cfg.users;
      };
    };
}
