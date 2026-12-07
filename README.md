# Homelab OCI images

Images are built with Nix from the `nixos-unstable` revision pinned in `flake.lock`.

## Borgmatic

The image includes Borg 1.x for existing Borg 1 repositories, PostgreSQL 18 client tools (`pg_dump`, `pg_dumpall`, `pg_restore`, and `psql`), `sshpass`, and OpenSSH client tools. Its default entrypoint is `borgmatic`.

### Build and test locally

On Linux with Nix flakes enabled and Docker installed:

```sh
nix run .#smoke-test
```

This builds and loads `borgmatic:local`, checks the installed tools, and runs a backup and restore. For Podman, use `CONTAINER_ENGINE=podman nix run .#smoke-test`.

To build the archive without a container engine:

```sh
nix build .#borgmatic-image
```

Use `path:.#` in place of `.#` if the flake files aren't tracked by Git yet.

### CI and publishing

GitHub Actions runs the smoke test on pull requests and every push to `main`. It publishes the tested Linux `amd64` image from `main` to `ghcr.io/<owner>/borgmatic` with a full commit SHA tag and a moving `main` tag. `<owner>` is the GitHub user or organization that owns the repository.

Use `ghcr.io/<owner>/borgmatic:main@sha256:…` in deployments so Renovate can track digest updates. If you're migrating from a `-rN` tag, switch to `main` and remove the old custom versioning rule. Renovate updates `flake.lock` here to bring in newer Nixpkgs packages.
