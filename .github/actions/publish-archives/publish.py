"""Publish one pair of tested archives. The caller serializes writers per tag."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
import uuid


def gh(*args, timeout=90):
    return subprocess.run(["gh", *args], check=True, text=True, timeout=timeout,
                          stdout=subprocess.PIPE).stdout


def api(path, *args):
    # Bypass stale inventories after uploads or renames. Never repeat a
    # mutation just because its response did not arrive.
    for attempt in range(3):
        try:
            suffix = "" if args else ("&" if "?" in path else "?") + f"_ci={time.time_ns()}"
            raw = gh("api", f"repos/{os.environ['GH_REPO']}/releases/{path}{suffix}", *args)
            return json.loads(raw) if raw else None
        except (subprocess.SubprocessError, ValueError):
            if args or attempt == 2:
                raise
            time.sleep(2 ** attempt)


def release_id(tag):
    try:
        return api("tags/" + tag)["id"]
    except subprocess.CalledProcessError as exc:
        # gh api writes the API response body to stdout on HTTP errors.
        if json.loads(exc.stdout).get("status") != "404":
            raise
    repo = os.environ["GH_REPO"]
    notes = "\n".join(f"https://github.com/{repo}/releases/download/{tag}/spiritlhl_{tag}_{arch}.tar.gz"
                      for arch in ("amd64", "arm64"))
    try:
        gh("release", "create", tag, "--latest=false", "--title", f"{tag} images", "--notes", notes)
    except subprocess.SubprocessError:
        # Concurrent creation and lost responses must resolve to this tag.
        pass
    return api("tags/" + tag)["id"]


def inventory(release):
    rows = api(f"{release}/assets?per_page=100")
    if not isinstance(rows, list) or len(rows) >= 100:
        raise RuntimeError("Expected a small, complete container release inventory")
    return {row["name"]: row for row in rows}


def matches(asset, size, digest):
    return (asset and asset.get("state") == "uploaded" and asset.get("size") == size
            and asset.get("digest") == digest)


def rename(asset, source, target):
    endpoint = f"assets/{asset['id']}"
    for attempt in range(3):
        current = api(endpoint)["name"]
        if current == target:
            return
        if current != source:
            raise RuntimeError(f"Unexpected name for asset {asset['id']}: {current}")
        try:
            result = api(endpoint, "--method", "PATCH", "-f", "name=" + target)
            if result["name"] == target:
                return
        except (subprocess.SubprocessError, ValueError):
            pass
        time.sleep(2 ** attempt)
    if api(endpoint)["name"] != target:
        raise RuntimeError(f"Could not confirm rename {source} -> {target}")


def remove_temporary(release, name, asset_id):
    for attempt in range(3):
        row = inventory(release).get(name)
        if row is None:
            return
        if row["id"] != asset_id:
            raise RuntimeError("Temporary asset identity changed")
        try:
            api(f"assets/{asset_id}", "--method", "DELETE")
        except subprocess.SubprocessError:
            pass
        time.sleep(2 ** attempt)
    if name in inventory(release):
        raise RuntimeError(f"Temporary asset remains: {name}")


def stage(release, tag, path, size, digest):
    for attempt in range(3):
        try:
            gh("release", "upload", tag, str(path), timeout=600)
        except subprocess.SubprocessError:
            # A timed out upload may have committed. Verify the actual
            # bytes by digest before deciding whether another POST is safe.
            pass
        row = inventory(release).get(path.name)
        if matches(row, size, digest):
            return row
        if row:
            remove_temporary(release, path.name, row["id"])
        if attempt < 2:
            time.sleep(2 ** attempt)
    raise RuntimeError(f"Failed to stage {path.name}")


def publish(tag):
    if not re.fullmatch("[a-z][a-z0-9-]*", tag):
        raise ValueError("Invalid system tag")
    files = [Path(f"spiritlhl_{tag}_{arch}.tar.gz") for arch in ("amd64", "arm64")]
    expected = {}
    for path in files:
        if path.is_symlink() or not path.is_file() or not path.stat().st_size:
            raise ValueError(f"Missing or invalid archive: {path}")
        subprocess.run(["gzip", "-t", str(path)], check=True)
        with path.open("rb") as f:
            digest = hashlib.file_digest(f, "sha256").hexdigest()
        expected[path.name] = (path.stat().st_size, "sha256:" + digest)

    release = release_id(tag)
    old = inventory(release)
    key = uuid.uuid4().hex
    staged = {}
    backups = {}
    try:
        with tempfile.TemporaryDirectory(dir=".") as tmp:
            for path in files:
                name = path.name
                if matches(old.get(name), *expected[name]):
                    continue
                temp = Path(tmp) / (name + ".ci-stage-" + key)
                os.link(path, temp)
                staged[name] = stage(release, tag, temp, *expected[name])
        current = inventory(release)
        if any(current.get(n, {}).get("id") != old.get(n, {}).get("id") for n in expected):
            raise RuntimeError("Release changed while staging")
        attempted = []
        try:
            for name, new in staged.items():
                attempted.append(name)
                if name in old:
                    backups[name] = name + ".ci-backup-" + key
                    rename(old[name], name, backups[name])
                rename(new, new["name"], name)
            live = inventory(release)
            for name, spec in expected.items():
                if not matches(live.get(name), *spec):
                    raise RuntimeError(f"Published digest mismatch for {name}")
        except Exception:
            # Reconcile by ID even when the failed PATCH actually committed.
            # Never delete a backup on a failed publication.
            for name in reversed(attempted):
                new = staged[name]
                rename(new, name, new["name"])
                if name in backups:
                    rename(old[name], backups[name], name)
            raise
        for name, backup in backups.items():
            remove_temporary(release, backup, old[name]["id"])
    finally:
        for name, new in staged.items():
            remove_temporary(release, new["name"], new["id"])
    for name, (_, digest) in expected.items():
        print(name, digest)


if __name__ == "__main__":
    publish(sys.argv[1])
