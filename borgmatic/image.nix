{ pkgs }:

let
  inherit (pkgs) lib dockerTools;

  name = "borgmatic";
  tag = "local";
  ref = "${name}:${tag}";

  image =
    assert lib.assertMsg (
      lib.versions.major pkgs.borgbackup.version == "1"
    ) "Existing repositories require Borg 1.";

    dockerTools.buildLayeredImage {
      inherit name tag;

      contents = with pkgs; [
        borgmatic
        borgbackup
        (lib.getBin postgresql_18)
        openssh
        sshpass
        bash
        coreutils
        diffutils
        gnugrep
        dockerTools.binSh
        dockerTools.usrBinEnv
        dockerTools.fakeNss
        dockerTools.caCertificates
      ];

      extraCommands = ''
        mkdir -p root tmp
        chmod 1777 tmp
        # OpenSSH uses the passwd home directory to locate ~/.ssh.
        sed -i '/^root:/s|:/var/empty:|:/root:|' etc/passwd
      '';

      config = {
        Entrypoint = [ "/bin/borgmatic" ];

        Env = [
          "HOME=/root"
          "PATH=/bin:/usr/bin"
          "SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt"
        ];
      };
    };
in
{
  inherit image;

  smokeTest = pkgs.writeShellApplication {
    name = "borgmatic-smoke-test";

    runtimeInputs = [ pkgs.gnugrep ];

    text = ''
      engine=''${CONTAINER_ENGINE:-docker}

      "$engine" load --input ${image}
      "$engine" run --rm ${ref} --version | grep -Fx '${pkgs.borgmatic.version}'

      "$engine" run --rm -i --entrypoint /bin/bash ${ref} -s <<'SMOKE_TEST'
      set -euo pipefail

      borg --version | grep -E '^borg 1\.'

      for client in pg_dump pg_dumpall pg_restore psql; do
        "$client" --version | grep -E 'PostgreSQL\) 18\.'
      done

      ssh -V
      ssh -G -T -F /dev/null backup.example | grep -E '^userknownhostsfile /root/\.ssh/known_hosts( |$)'
      sshpass -V

      cd "$(mktemp -d)"
      printf 'backup smoke test\n' > original

      cat > config.yaml <<'CONFIG'
      source_directories:
        - original
      repositories:
        - path: repository
      archive_name_format: smoke-test
      CONFIG

      borgmatic --config config.yaml repo-create --encryption none
      borgmatic --config config.yaml create
      borg extract --stdout repository::smoke-test original | cmp original -
      SMOKE_TEST
    '';
  };
}
