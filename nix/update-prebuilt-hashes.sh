#!/usr/bin/env python3
"""Regenerate nix/droidloom-packages.json for a Droidloom release.

Run this after fast-forwarding this tree to a new Droidloom release (or after
bumping packaging/arch/version.json upstream) so the pinned prebuilt package
hashes match the published artifacts:

    ./nix/update-prebuilt-hashes.sh [--verify]

Versions and hashes come from the pacman repository database Droidloom
publishes per architecture (droidloom/{arch}/droidloom.db). The database
names one package per component, so every component keeps the version
Droidloom currently ships: the image, runtime and GUI follow the release,
the base partitions stay at their last rebuild, and the optional gapps and
microG add-ons have their own upstream versions. The database also carries
the SHA-256 pacman verifies after download, so this needs a few kilobytes
instead of the gigabytes of packages.

The three base partitions are re-verified at build time against the hashes
in the published base.json manifests, so those are copied from there.

--verify additionally downloads every package and compares it against the
pin, which is what the Nix build will do anyway; use it to check a pin
without building.
"""

import gzip
import io
import json
import sys
import tarfile
import urllib.request
from pathlib import Path

PAGES_BASE_URL = "https://denialwm.github.io/droidloom"
PACKAGE_BASE_URL = "https://github.com/denialwm/droidloom/releases/download/packages"
ARCHITECTURES = ("x86_64", "aarch64")
COMPONENTS = ("runtime", "image", "base", "gui", "gapps", "microg")
PACKAGE_NAMES = {f"droidloom-{component}": component for component in COMPONENTS}


def fetch(url: str) -> bytes:
    with urllib.request.urlopen(url) as response:
        return response.read()


def version_key(version: str) -> tuple:
    """Order packaging versions (epoch-, release-aware enough for this use)."""
    key: list = []
    for part in version.replace("-", ".").split("."):
        key.append((0, int(part), "") if part.isdigit() else (1, 0, part))
    return tuple(key)


def database_packages(arch: str) -> dict[str, dict]:
    """The components in the pacman database, newest version first."""
    raw = fetch(f"{PAGES_BASE_URL}/{arch}/droidloom.db")
    if raw[:2] == b"\x1f\x8b":
        raw = gzip.decompress(raw)
    found: dict[str, list[dict]] = {}
    with tarfile.open(fileobj=io.BytesIO(raw)) as archive:
        for entry in archive.getmembers():
            if not entry.isfile() or not entry.name.endswith("/desc"):
                continue
            fields: dict[str, list[str]] = {}
            key = None
            for line in archive.extractfile(entry).read().decode().splitlines():
                if line.startswith("%") and line.endswith("%"):
                    key = line.strip("%")
                    fields[key] = []
                elif key is not None and line:
                    fields[key].append(line)
            name = (fields.get("NAME") or [""])[0]
            component = PACKAGE_NAMES.get(name)
            sha256 = (fields.get("SHA256SUM") or [""])[0]
            version = (fields.get("VERSION") or [""])[0]
            if component is None or not sha256 or not version:
                continue
            found.setdefault(component, []).append(
                {"version": version, "sha256": sha256}
            )
    packages: dict[str, dict] = {}
    for component, entries in found.items():
        entries.sort(key=lambda entry: version_key(entry["version"]), reverse=True)
        packages[component] = entries[0]
        if len(entries) > 1:
            print(
                f"{arch} {component}: {len(entries)} versions in the database, "
                f"pinning {entries[0]['version']}",
                file=sys.stderr,
            )
    missing = [component for component in COMPONENTS if component not in packages]
    if missing:
        raise SystemExit(f"{arch}: the pacman database has no {missing}")
    return packages


def sha256_file(path: Path) -> str:
    import hashlib

    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def verify(arch: str, component: str, pin: dict) -> None:
    name = f"droidloom-{component}-{pin['version']}-{arch}.pkg.tar.zst"
    target = Path(__file__).resolve().parent / f".cache-{name}"
    try:
        if not target.exists():
            print(f"verifying {name} ...")
            target.write_bytes(fetch(f"{PACKAGE_BASE_URL}/{name}"))
        actual = sha256_file(target)
    finally:
        target.unlink(missing_ok=True)
    if actual != pin["sha256"]:
        raise SystemExit(
            f"{arch} {component}: downloaded {actual}, pinned {pin['sha256']}"
        )


def main() -> int:
    verify_downloads = "--verify" in sys.argv[1:]
    repo = Path(__file__).resolve().parent.parent
    release = json.loads((repo / "packaging" / "arch" / "version.json").read_text())
    expected = f"{release['version']}-{release['release']}"

    architectures: dict[str, dict] = {}
    for arch in ARCHITECTURES:
        entry = database_packages(arch)
        if verify_downloads:
            for component in COMPONENTS:
                verify(arch, component, entry[component])
        for component in ("runtime", "image"):
            if entry[component]["version"] != expected:
                print(
                    f"warning: {arch} {component} is pinned at "
                    f"{entry[component]['version']}, but packaging/arch/version.json "
                    f"says {expected}",
                    file=sys.stderr,
                )
        manifest = json.loads(fetch(f"{PAGES_BASE_URL}/{arch}/base.json"))
        if manifest["version"] != entry["base"]["version"]:
            print(
                f"warning: published base.json for {arch} is "
                f"{manifest['version']}, but the base package is "
                f"{entry['base']['version']}",
                file=sys.stderr,
            )
        entry["partitions"] = {
            name: digest for name, digest in sorted(manifest["images"].items())
        }
        architectures[arch] = entry

    output = {
        "comment": (
            "Pinned Droidloom release packages from "
            "https://github.com/denialwm/droidloom/releases/download/packages. "
            "Each component keeps the version Droidloom publishes for it: the "
            "base partitions change far less often than the image and runtime, "
            "and the gapps/microG add-ons have their own upstream versions. "
            "Regenerate with nix/update-prebuilt-hashes.sh."
        ),
        "architectures": architectures,
    }
    destination = repo / "nix" / "droidloom-packages.json"
    destination.write_text(json.dumps(output, indent=2) + "\n")
    print(f"wrote {destination}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
