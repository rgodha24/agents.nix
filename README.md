# agents.nix

Nix packages for coding agents, each tracking the fastest release channel upstream publishes. A GitHub Action checks every hour and commits the bumps.

| Package | Binary | Channel | Source |
|---|---|---|---|
| `agy` | `agy` | the CLI's own update manifest | `antigravity-public` GCS bucket |
| `claude-code` | `claude` | `latest` (same as npm `next`) | `downloads.claude.ai` native binary |
| `codex` | `codex` | alpha pre-releases | `openai/codex` `codex-package-*` release tarball |
| `herdr` | `herdr` | preview builds from main, or a release if newer | `herdrdev/herdr` release binary (detects Nix and skips self-update) |
| `opencode` | `opencode` | every GitHub release | `anomalyco/opencode` release binary |
| `pi` | `pi` | every GitHub release | `badlogic/pi-mono` release binary |
| `t3code` | `t3` | nightly | `pingdotgg/t3code` release tarball |

Every package is upstream's prebuilt binary (patched for NixOS on Linux), so there is nothing to compile and no binary cache to set up. Systems: `x86_64-linux`, `aarch64-linux`, `aarch64-darwin`.

Self-updaters are turned off where the agent has a switch for it (`AGY_CLI_DISABLE_AUTO_UPDATE`, `DISABLE_AUTOUPDATER`, `OPENCODE_DISABLE_AUTOUPDATE`, `PI_SKIP_VERSION_CHECK`).

## Use

```nix
inputs.agents.url = "github:rgodha24/agents.nix";

# then
home.packages = with agents.packages.${system}; [agy claude-code codex herdr opencode pi t3code];
# or nixpkgs.overlays = [agents.overlays.default];
```

Pull new versions with `nix flake update agents`.

## Update by hand

```sh
scripts/update.py            # every agent
scripts/update.py t3code     # just one
```

A release is picked only once its assets for all three systems are uploaded. Versions compare by semver, so a hotfix published after a newer alpha does not move a package backwards.
