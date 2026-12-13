#!/usr/bin/env python3
"""Point sources.json at the newest release of each agent on its fastest channel.

Usage: scripts/update.py [agent ...]   (default: every agent)

A release is only picked once every system's asset has been uploaded, so a
release that is still publishing is skipped until a later run. Hashes are only
re-fetched for agents whose version changed. Prints one "name: old -> new" line
per bump, which the update workflow uses as the commit message.
"""

import json
import os
import re
import subprocess
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / "sources.json"
SYSTEMS = ["x86_64-linux", "aarch64-linux", "aarch64-darwin"]


def http_get(url, accept="application/json"):
    headers = {"Accept": accept, "User-Agent": "agents-nix-updater"}
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
    if token and url.startswith("https://api.github.com/"):
        headers["Authorization"] = f"Bearer {token}"
    with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=30) as resp:
        return resp.read().decode()


def version_key(version):
    """Semver-ish ordering: 0.178.0-alpha.5 > 0.177.4, and 1.0.0 > 1.0.0-rc.1.
    Upstreams publish hotfixes for older lines after newer pre-releases, so
    publish time alone would step backwards."""
    match = re.match(r"(\d+)\.(\d+)\.(\d+)(?:-(.+))?", version)
    if not match:
        return ((-1,),)
    core = tuple(int(match.group(i)) for i in (1, 2, 3))
    pre = match.group(4)
    if pre is None:
        return (core, (1,))
    parts = tuple((0, int(p), "") if p.isdigit() else (1, 0, p) for p in re.split(r"[.\-]", pre))
    return (core, (0,) + parts)


def github_release(repo, tag_pattern, asset_names, by_date=False, version_of=None):
    """Newest non-draft release (pre-releases included) whose tag matches and
    whose assets for every system are all uploaded. Newest means highest
    version, or latest published with by_date (for date-tagged builds)."""
    releases = json.loads(http_get(f"https://api.github.com/repos/{repo}/releases?per_page=50"))
    version_of = version_of or (lambda match: match.group(1))
    candidates = []
    for release in releases:
        match = re.fullmatch(tag_pattern, release["tag_name"])
        if not release["draft"] and match:
            candidates.append((version_of(match), release))
    if by_date:
        candidates.sort(key=lambda c: c[1].get("published_at") or "", reverse=True)
    else:
        candidates.sort(key=lambda c: version_key(c[0]), reverse=True)
    for version, release in candidates:
        uploaded = {
            a["name"]: a["browser_download_url"]
            for a in release["assets"]
            if a.get("state", "uploaded") == "uploaded"
        }
        wanted = {system: asset_names(version, system) for system in SYSTEMS}
        if all(name in uploaded for name in wanted.values()):
            return version, {system: uploaded[name] for system, name in wanted.items()}
    raise RuntimeError(f"{repo}: no release matching {tag_pattern} has all assets uploaded")


def claude_code():
    base = "https://downloads.claude.ai/claude-code-releases"
    version = http_get(f"{base}/latest", accept="text/plain").strip()
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise RuntimeError(f"claude-code: unexpected version {version!r}")
    plat = {"x86_64-linux": "linux-x64", "aarch64-linux": "linux-arm64", "aarch64-darwin": "darwin-arm64"}
    return version, {s: f"{base}/{version}/{plat[s]}/claude" for s in SYSTEMS}


def codex():
    triple = {
        "x86_64-linux": "x86_64-unknown-linux-musl",
        "aarch64-linux": "aarch64-unknown-linux-musl",
        "aarch64-darwin": "aarch64-apple-darwin",
    }
    return github_release(
        "openai/codex", r"rust-v(.+)", lambda v, s: f"codex-package-{triple[s]}.tar.gz"
    )


def opencode():
    name = {
        "x86_64-linux": "opencode-linux-x64.tar.gz",
        "aarch64-linux": "opencode-linux-arm64.tar.gz",
        "aarch64-darwin": "opencode-darwin-arm64.zip",
    }
    return github_release("anomalyco/opencode", r"v(\d.*)", lambda v, s: name[s])


def pi():
    plat = {"x86_64-linux": "linux-x64", "aarch64-linux": "linux-arm64", "aarch64-darwin": "darwin-arm64"}
    return github_release("badlogic/pi-mono", r"v(\d.*)", lambda v, s: f"pi-{plat[s]}.tar.gz")


def t3code():
    plat = {"x86_64-linux": "linux-x64", "aarch64-linux": "linux-arm64", "aarch64-darwin": "darwin-arm64"}
    return github_release("pingdotgg/t3code", r"v(\d.*)", lambda v, s: f"t3-{v}-{plat[s]}.tar.gz")


def agy():
    """The manifests the CLI's own auto-updater reads, one per platform."""
    base = "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests"
    plat = {"x86_64-linux": "linux_amd64", "aarch64-linux": "linux_arm64", "aarch64-darwin": "darwin_arm64"}
    manifests = {s: json.loads(http_get(f"{base}/{plat[s]}.json")) for s in SYSTEMS}
    versions = {m["version"] for m in manifests.values()}
    if len(versions) != 1:  # platforms mid-rollout; wait for them to agree
        raise RuntimeError(f"agy: platforms disagree on version: {sorted(versions)}")
    return versions.pop(), {s: m["url"] for s, m in manifests.items()}


def herdr():
    """Preview builds are cut from main between tagged releases; take whichever
    of a preview or a v* release was published last."""
    plat = {"x86_64-linux": "linux-x86_64", "aarch64-linux": "linux-aarch64", "aarch64-darwin": "macos-aarch64"}

    def version_of(match):
        if match.group(1):
            return match.group(1)
        return f"0-unstable-{match.group(2)}-{match.group(3)[:8]}"

    return github_release(
        "herdrdev/herdr",
        r"v(\d.*)|preview-(\d{4}-\d{2}-\d{2})-([0-9a-f]+)",
        lambda v, s: f"herdr-{plat[s]}",
        by_date=True,
        version_of=version_of,
    )


AGENTS = {
    "agy": agy,
    "claude-code": claude_code,
    "codex": codex,
    "herdr": herdr,
    "opencode": opencode,
    "pi": pi,
    "t3code": t3code,
}


def prefetch(url):
    out = subprocess.run(
        ["nix", "store", "prefetch-file", "--json", "--hash-type", "sha256", url],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    return json.loads(out)["hash"]


def main():
    names = sys.argv[1:] or list(AGENTS)
    unknown = [n for n in names if n not in AGENTS]
    if unknown:
        sys.exit(f"unknown agent(s): {', '.join(unknown)}; known: {', '.join(AGENTS)}")

    sources = json.loads(SOURCES.read_text()) if SOURCES.exists() else {}
    failed = False
    for name in names:
        old = sources.get(name, {})
        try:
            version, urls = AGENTS[name]()
            if old.get("version") == version and set(old.get("systems", {})) == set(SYSTEMS):
                continue
            systems = {s: {"url": urls[s], "hash": prefetch(urls[s])} for s in SYSTEMS}
        except Exception as err:  # one broken upstream must not block the others
            print(f"{name}: update failed: {err}", file=sys.stderr)
            failed = True
            continue
        sources[name] = {"version": version, "systems": systems}
        print(f"{name}: {old.get('version', 'new')} -> {version}")

    SOURCES.write_text(json.dumps(dict(sorted(sources.items())), indent=2) + "\n")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
