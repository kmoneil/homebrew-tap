#!/usr/bin/env python3
"""Point chartshot.rb at a chartshot release, and refuse to do it on anything unverified.

The formula names four archives from one release, one for each of four
platforms, and each has the digest Homebrew checks after downloading it. A
bump is those eight lines and nothing else.

Each digest is read from the release's checksums.txt *and* re-derived from the
archive downloaded from the URL the formula will carry. checksums.txt is
published by the same workflow that built the archives, so believing it alone
is believing one source twice; hashing the download proves the bytes a user
will fetch are the bytes the manifest names.

It writes nothing until every check has passed, so a failure leaves the formula
alone rather than half-edited.

It never moves the formula back. A dispatch can name any tag, and a release
workflow run again on an old tag sends that tag here, so "the release that was
announced last" is not "the newest release". A tag older than the one the
formula names is refused before anything is downloaded. Going back on purpose
is a hand edit, which is the right cost for it.

This is bump-zigdep.py for chartshot's archives, which carry the version in
their names (chartshot_0.1.0_darwin_arm64.tar.gz), as jr's do: so each URL's
platform is read from the name it has, and the name it gets is written from
the new version. A name whose version is not its URL's tag is refused.
"""

from __future__ import annotations

import argparse
import hashlib
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

# Homebrew picks one archive at install time. The release also publishes two
# Windows zips, which no formula names.
PLATFORMS = [("darwin", "arm64"), ("darwin", "amd64"), ("linux", "arm64"), ("linux", "amd64")]

URL_LINE = re.compile(
    r'^(?P<indent>\s*)url "https://github\.com/(?P<repo>[^/"]+/[^/"]+)'
    r'/releases/download/(?P<tag>v[^/"]+)/(?P<asset>[^"/]+)"\s*$'
)
SHA_LINE = re.compile(r'^(?P<indent>\s*)sha256 "(?P<digest>[0-9a-f]{64})"\s*$')
ARCHIVE = re.compile(r"^chartshot_(?P<version>[^_]+)_(?P<os>[a-z0-9]+)_(?P<arch>[a-z0-9]+)\.tar\.gz$")


def archive(version: str, os_: str, arch: str) -> str:
    """The name a release gives one platform's archive."""
    return f"chartshot_{version}_{os_}_{arch}.tar.gz"


class Refused(Exception):
    """A check failed. The formula is not written."""


def fetch(url: str, dest: Path | None = None) -> bytes:
    """Read a URL, saving it when asked. A release asset is public: no token."""
    try:
        with urllib.request.urlopen(url) as response:  # noqa: S310 - https, fixed host
            data = response.read()
    except urllib.error.HTTPError as err:
        raise Refused(f"{url} answered {err.code} {err.reason}") from err
    except urllib.error.URLError as err:
        raise Refused(f"{url} could not be reached: {err.reason}") from err
    if dest is not None:
        dest.write_bytes(data)
    return data


def read_checksums(text: str) -> dict[str, str]:
    """Parse `sha256sum` output into file name -> digest."""
    out: dict[str, str] = {}
    for line in text.splitlines():
        parts = line.split()
        if len(parts) != 2:
            continue
        digest, name = parts[0], parts[1].lstrip("*")
        if re.fullmatch(r"[0-9a-f]{64}", digest):
            out[name] = digest
    if not out:
        raise Refused("checksums.txt held no digests, so nothing could be checked against it")
    return out


def find_pairs(lines: list[str]) -> list[tuple[int, re.Match[str], int]]:
    """Locate every url line and the sha256 line under it.

    The sha256 must be the very next line. Homebrew writes them that way and so
    does this script; anything else is a formula whose shape has moved, and
    rewriting a shape nobody has looked at is how a bump silently pairs a URL
    with somebody else's digest.
    """
    pairs = []
    for i, line in enumerate(lines):
        url = URL_LINE.match(line)
        if not url:
            continue
        if i + 1 >= len(lines) or not SHA_LINE.match(lines[i + 1]):
            raise Refused(f"line {i + 1} names a file with no sha256 under it: {line.strip()}")
        pairs.append((i, url, i + 1))
    return pairs


def release(tag: str, where: str) -> tuple[int, int, int]:
    """vX.Y.Z as three numbers, so that v0.2.10 comes after v0.2.9."""
    m = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)", tag)
    if not m:
        raise Refused(f"{where} {tag}, which is not a release tag, so which is newer cannot be told")
    return int(m[1]), int(m[2]), int(m[3])


def plan(formula: Path, tag: str, repo: str) -> tuple[str, list[tuple[str, str, str]]]:
    """Work out the new formula text without writing it."""
    lines = formula.read_text().splitlines(keepends=True)
    pairs = find_pairs(lines)

    if len(pairs) != len(PLATFORMS):
        raise Refused(
            f"{formula} names {len(pairs)} files and this script knows "
            f"{len(PLATFORMS)}. The formula's shape moved; read it before bumping it"
        )

    # Four known platforms, none twice, in four pairs: so each is there exactly once.
    seen: set[tuple[str, str]] = set()
    platform_of: dict[int, tuple[str, str]] = {}
    for line_no, url, _ in pairs:
        if url["repo"] != repo:
            raise Refused(f"line {line_no + 1} points at {url['repo']}, not {repo}")
        name = ARCHIVE.match(url["asset"])
        if not name or (name["os"], name["arch"]) not in PLATFORMS:
            raise Refused(
                f"line {line_no + 1} names {url['asset']}, which is not a file this script knows"
            )
        if f"v{name['version']}" != url["tag"]:
            raise Refused(
                f"line {line_no + 1} names {url['asset']} under {url['tag']}: "
                "the archive's version is not its release's"
            )
        key = (name["os"], name["arch"])
        if key in seen:
            raise Refused(f"{key[0]}/{key[1]} is named twice")
        seen.add(key)
        platform_of[line_no] = key

    # Before anything is fetched: a downgrade is refused for what it is, not
    # for whatever the old release happens to be missing.
    wanted = release(tag, "the tag to bump to is")
    for line_no, url, _ in pairs:
        if release(url["tag"], f"line {line_no + 1} points at") > wanted:
            raise Refused(
                f"{formula.name} points at {url['tag']}, which is newer than {tag}. "
                "A bump never moves a formula back; to go back on purpose, edit it by hand"
            )

    base = f"https://github.com/{repo}/releases/download/{tag}"
    published = read_checksums(fetch(f"{base}/checksums.txt").decode())

    # Saved, not only hashed: verify-provenance.py asks gh about these copies,
    # the same bytes the digests below were derived from.
    downloads = Path(os.environ.get("CHARTSHOT_DOWNLOAD_DIR", "dist"))
    downloads.mkdir(parents=True, exist_ok=True)

    version = tag.removeprefix("v")
    changed: list[tuple[str, str, str]] = []
    for line_no, url, sha_no in pairs:
        asset = archive(version, *platform_of[line_no])
        if asset not in published:
            raise Refused(f"{tag} publishes no {asset}")
        want = published[asset]
        new_url = f"{base}/{asset}"
        got = hashlib.sha256(fetch(new_url, downloads / asset)).hexdigest()
        if got != want:
            # The manifest and the bytes behind the URL disagree. Whichever is
            # wrong, the formula must carry neither.
            raise Refused(
                f"{asset} hashes to {got} and checksums.txt says {want}. "
                "The archive and the manifest disagree; nothing is written"
            )
        lines[line_no] = f'{url["indent"]}url "{new_url}"\n'
        lines[sha_no] = f'{SHA_LINE.match(lines[sha_no])["indent"]}sha256 "{want}"\n'
        changed.append((asset, want, new_url))

    return "".join(lines), changed


def emit(name: str, value: str) -> None:
    """Report to the workflow, when there is one to report to."""
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as fh:
            fh.write(f"{name}={value}\n")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--tag", required=True, help="the chartshot tag to point at, e.g. v0.1.0")
    ap.add_argument("--formula", default="chartshot.rb", type=Path)
    ap.add_argument("--repo", default="kmoneil/chartshot-cli")
    ap.add_argument(
        "--check",
        action="store_true",
        help="say what would change and write nothing",
    )
    args = ap.parse_args(argv)

    # vX.Y.Z and nothing else: a prerelease is not something to install.
    if not re.fullmatch(r"v\d+\.\d+\.\d+", args.tag):
        print(f"refused: {args.tag} is not a release tag", file=sys.stderr)
        return 2

    try:
        text, changed = plan(args.formula, args.tag, args.repo)
    except Refused as err:
        print(f"refused: {err}", file=sys.stderr)
        return 1

    version = args.tag.removeprefix("v")
    emit("version", version)
    name = args.formula.name

    if text == args.formula.read_text():
        # Idempotent on purpose: a re-run of a release dispatches again, and the
        # second one has nothing to do rather than something to undo.
        print(f"{name} already points at {version}; nothing to do")
        emit("changed", "false")
        return 0

    for asset, digest, _ in changed:
        print(f"{asset}  {digest}")
    emit("changed", "true")

    if args.check:
        print("--check: the formula is unchanged on disk")
        return 0

    args.formula.write_text(text)
    print(f"{name} now points at {version}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
