# odu's secrets. External Secrets syncs each 1Password item (`Kubernetes`
# vault) to the Secret the Deployment reads; the CI lane key is agenix.
{ config, pkgs, ... }:
let
  app = config.k8s.apps.odu;
  laneKey = config.age.secrets."odu-ci-ssh";
  # The ssh module's Secret, minus the private key, which joins it at boot.
  laneSshTemplate = pkgs.writeText "odu-lane-ssh.json" (builtins.toJSON {
    apiVersion = "v1";
    kind = "Secret";
    metadata = { inherit (app) namespace; name = app.ssh.secretName; };
    stringData."id_ed25519.pub" = builtins.readFile ../../../secrets/odu-ci-ssh.pub;
  });
  laneSshManifest = "/run/odu-lane-ssh/secret.yaml";
in
{
  k8s.apps.odu.onepassword = {
    # Cache root token. On a daemon with a door its only job is granting roles
    # (`odu surface auth user_grant`); it is not a principal.
    "odu-root-token".token = "odu-root-token/token";
    # The GitHub App behind sign-in (server mode). The ID goes into the
    # environment; the secret is read from a mounted file.
    "odu-github-app" = {
      client_id = "odu-github-app/client_id";
      client_secret = "odu-github-app/client_secret";
    };
    # The cloudflare row's API token (Zone:DNS:Edit, Zone:Read,
    # Account:Cloudflare Tunnel:Edit). Read from a mounted file.
    "odu-cloudflare".api_token = "odu-cloudflare/api_token";
    # The `r2` cache store's S3 keys (an R2 token scoped to its bucket). An
    # init container joins them into the one credentials file odu reads.
    "odu-r2" = {
      access_key_id = "odu-r2/access_key_id";
      secret_access_key = "odu-r2/secret_access_key";
    };
  };

  # The CI lane key, shared with the lanes' authorized_keys (k8s/odu-lane.nix)
  # and workstation clients (modules/home/cli/odu.nix). K3s applies the
  # rendered Secret like any other manifest; JSON is YAML.
  age.secrets."odu-ci-ssh".file = ../../../secrets/odu-ci-ssh.age;
  systemd.services.odu-lane-ssh = {
    description = "Render odu's CI lane SSH Secret for K3s";
    wantedBy = [ "multi-user.target" ];
    before = [ "k3s.service" ];
    restartTriggers = [ laneKey.file laneSshTemplate ];
    serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
    script = ''
      umask 077
      mkdir -p ${dirOf laneSshManifest}
      ${pkgs.jq}/bin/jq --rawfile key ${laneKey.path} '.stringData.id_ed25519 = $key' \
        ${laneSshTemplate} > ${laneSshManifest}.tmp
      mv ${laneSshManifest}.tmp ${laneSshManifest}
    '';
  };
  services.k3s.manifests.odu-lane-ssh.source = laneSshManifest;
}
