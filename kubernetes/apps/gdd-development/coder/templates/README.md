# Coder workspace templates

Each template is a category of work, not a single project: you pick the repo
when creating a workspace. Every workspace is one Deployment + one `ceph-block`
home PVC in `gdd-development`, on `codercom/enterprise-base:ubuntu` (uid 1000,
no root). Tools are installed into the home disk with [mise], so only the
first start is slow; later starts take seconds.

| Template | Tools | Repos offered |
|---|---|---|
| `homeops` | repo `.mise.toml` (kubectl, flux, helm, sops, talosctl, omnictl, task, tofu, ...) + k9s; in-cluster kubeconfig | homeops, home-ops, reference home-ops repos |
| `go` | Go, Node LTS, pnpm, golangci-lint, protoc, task | keepit, itrack, doorman, BGTracker, pangolin-operator, pangolinapi, netbird, authentik-operator, autobowl |
| `node` | Node LTS, pnpm, bun, task | pangolin, tailboot, dockhand, rocketchat-patches, upstream refs |
| `python` | Python 3.13, uv, ruff, Node LTS, task | Ghostwriter, rating-polls, KeyForge3D, authentik |
| `iot` | Python, uv, ESPHome, PlatformIO, task | kegwatch, velxio-gdd, ha, RC Excavator |
| `general` | task + whatever the repo's mise config asks for | containers, seclab, ollama-intel-arc, anything via Custom URL |

Every workspace also gets code-server, VS Code Desktop, web terminal, SSH,
git commit signing with your Coder key, and (optional) Claude Code.

## Layout

- `_shared/workspace.tf`: parameters, agent, modules, PVC, Deployment.
- `<template>/template.tf`: `local.template` (repos, tools, extensions,
  sizes, ServiceAccount, extra startup script).
- `push.sh`: copies `_shared` + one folder into a temp dir and pushes it.

## Push

```sh
coder login https://coder.gddnet.io
export CLAUDE_CODE_OAUTH_TOKEN=...   # optional, `claude setup-token`
./push.sh --check                    # tofu validate all, push nothing
./push.sh                            # push all
./push.sh homeops                    # push one
```

Set `CLAUDE_CODE_OAUTH_TOKEN` on every push, or the new version gets an empty
token.

## One-time setup

- **Git over SSH:** add your Coder public key (`coder publickey`, or
  Account → SSH Keys) to GitHub and to Forgejo. Workspaces use it for clone,
  push and commit signing.
  `git@git.gddnet.io:` is routed to `forgejo-ssh.gdd-service` by `~/.ssh/config`,
  because Forgejo SSH is not exposed outside the cluster.
- **homeops cluster access:** `app/workspace-rbac.yaml` (ServiceAccount
  `coder-homeops`: `view` + patch on Flux objects). Must be applied before a
  homeops workspace with "Read-only" access starts. Secrets are not readable
  and nothing can be written except Flux reconcile/suspend/resume.
- **SOPS / Talos / Omni:** not mounted. Copy `age.key`, `talosconfig` or
  `omniconfig` into the workspace home yourself if you need them there.

## Limits

- No Docker daemon (namespace PodSecurity is `baseline`, so no privileged
  pods). Build images in CI, or add a remote BuildKit later.
- Playwright browsers need apt packages, which need root; run browser tests
  in CI or a custom image.
- mise "latest" versions are re-resolved on each start. Pin a version in
  `tools` to stop that.

[mise]: https://mise.jdx.dev
