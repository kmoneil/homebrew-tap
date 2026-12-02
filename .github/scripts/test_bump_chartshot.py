#!/usr/bin/env python3
"""Tests for bump-chartshot.py, and mostly for the refusals.

The happy path is checked every release by the workflow that runs the script:
brew installs the formula it wrote and runs the binary. What that run cannot
show is a refusal, because a healthy release does not produce one. These do.

Every file is served different bytes, so every digest differs. That is what
lets a test see a digest land beside the wrong URL: with one body for all four,
a rewrite that gave darwin's URL linux's digest would pass.

This is test_bump_zigdep.py for chartshot's names, which carry the version, and
one refusal more: an archive whose version is not its URL's tag.
"""

from __future__ import annotations

import contextlib
import hashlib
import importlib.util
import io
import os
import tempfile
import unittest
import unittest.mock
import urllib.error
from pathlib import Path

HERE = Path(__file__).parent
SPEC = importlib.util.spec_from_file_location("bump_chartshot", HERE / "bump-chartshot.py")
bump = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(bump)

REPO = "kmoneil/chartshot-cli"
OLD = f"https://github.com/{REPO}/releases/download/v1.0.0"
ZERO = "0" * 64
BASE = f"https://github.com/{REPO}/releases/download/v2.0.0"

FORMULA = f"""class Chartshot < Formula
  on_macos do
    if Hardware::CPU.arm?
      url "{OLD}/chartshot_1.0.0_darwin_arm64.tar.gz"
      sha256 "{ZERO}"
    else
      url "{OLD}/chartshot_1.0.0_darwin_amd64.tar.gz"
      sha256 "{ZERO}"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "{OLD}/chartshot_1.0.0_linux_arm64.tar.gz"
      sha256 "{ZERO}"
    else
      url "{OLD}/chartshot_1.0.0_linux_amd64.tar.gz"
      sha256 "{ZERO}"
    end
  end
end
"""

# The four archives of v2.0.0 the formula names, in the formula's order.
ASSETS = [bump.archive("2.0.0", os_, arch) for os_, arch in bump.PLATFORMS]
# What a release publishes, the Windows zips no formula names included.
PUBLISHED = ASSETS + ["chartshot_2.0.0_windows_amd64.zip", "chartshot_2.0.0_windows_arm64.zip"]


def body(name: str) -> bytes:
    return f"the bytes of {name}".encode()


def digest(name: str) -> str:
    return hashlib.sha256(body(name)).hexdigest()


def honest() -> dict[str, str]:
    return {n: digest(n) for n in PUBLISHED}


class Stub:
    """Stands in for the network: a manifest, and different bytes per file."""

    def __init__(self, manifest: dict[str, str], bodies: dict[str, bytes] | None = None):
        self.manifest, self.bodies = manifest, bodies or {}
        self.urls: list[str] = []

    def __call__(self, url: str, dest: Path | None = None) -> bytes:
        self.urls.append(url)
        name = url.rsplit("/", 1)[1]
        if name == "checksums.txt":
            return "".join(f"{d}  {n}\n" for n, d in self.manifest.items()).encode()
        data = self.bodies.get(name, body(name))
        if dest is not None:
            dest.write_bytes(data)
        return data


class PlanTest(unittest.TestCase):
    def setUp(self):
        scratch = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.formula = scratch / "chartshot.rb"
        self.formula.write_text(FORMULA)
        self.addCleanup(setattr, bump, "fetch", bump.fetch)
        # The script saves what it downloads so the workflow can check its
        # provenance. Under test that lands somewhere temporary: the default
        # is ./dist, and a suite that writes into the repository it is testing
        # gets those files committed by the next `git add -A`.
        self.downloads = scratch / "downloads"
        os.environ["CHARTSHOT_DOWNLOAD_DIR"] = str(self.downloads)
        self.addCleanup(os.environ.pop, "CHARTSHOT_DOWNLOAD_DIR", None)

    def use(self, manifest, bodies=None):
        bump.fetch = Stub(manifest, bodies)
        return bump.fetch

    def refusal(self, text=None):
        if text is not None:
            self.assertNotEqual(text, FORMULA, "the test's own edit did not happen")
            self.formula.write_text(text)
        with self.assertRaises(bump.Refused) as caught:
            bump.plan(self.formula, "v2.0.0", REPO)
        return str(caught.exception)

    def test_a_manifest_the_file_contradicts_is_refused(self):
        """The one that matters: checksums.txt says one thing, the bytes another."""
        self.use(honest(), {"chartshot_2.0.0_linux_amd64.tar.gz": b"not what the manifest hashed"})
        self.assertIn("chartshot_2.0.0_linux_amd64.tar.gz hashes to", self.refusal())
        self.assertEqual(self.formula.read_text(), FORMULA, "the formula was written anyway")

    def test_a_release_missing_a_platform_is_refused(self):
        manifest = honest()
        del manifest["chartshot_2.0.0_linux_arm64.tar.gz"]
        self.use(manifest)
        self.assertIn("v2.0.0 publishes no chartshot_2.0.0_linux_arm64.tar.gz", self.refusal())

    def test_an_empty_manifest_is_refused(self):
        self.use({})
        self.assertIn("checksums.txt held no digests", self.refusal())

    def test_a_formula_missing_a_platform_is_refused(self):
        """A shape this script does not know is for a person to read first."""
        self.use(honest())
        block = f'    else\n      url "{OLD}/chartshot_1.0.0_linux_amd64.tar.gz"\n      sha256 "{ZERO}"\n'
        self.assertIn("names 3 files and this script knows 4", self.refusal(FORMULA.replace(block, "")))

    def test_a_url_with_no_digest_under_it_is_refused(self):
        self.use(honest())
        gap = FORMULA.replace('chartshot_1.0.0_darwin_amd64.tar.gz"\n', 'chartshot_1.0.0_darwin_amd64.tar.gz"\n\n')
        self.assertIn("names a file with no sha256 under it", self.refusal(gap))

    def test_a_url_in_another_repository_is_refused(self):
        self.use(honest())
        moved = FORMULA.replace(f"{REPO}/releases/download/v1.0.0/chartshot_1.0.0_linux_amd64", "someone/chartshot-cli/releases/download/v1.0.0/chartshot_1.0.0_linux_amd64")
        self.assertIn(f"points at someone/chartshot-cli, not {REPO}", self.refusal(moved))

    def test_a_file_this_script_does_not_know_is_refused(self):
        self.use(honest())
        odd = FORMULA.replace("chartshot_1.0.0_linux_amd64.tar.gz", "chartshot_1.0.0_linux_riscv64.tar.gz")
        self.assertIn("names chartshot_1.0.0_linux_riscv64.tar.gz, which is not a file this script knows", self.refusal(odd))

    def test_a_zip_is_not_a_file_this_script_knows(self):
        """The Windows zips are Scoop's; a formula naming one has been mis-edited."""
        self.use(honest())
        odd = FORMULA.replace("chartshot_1.0.0_linux_amd64.tar.gz", "chartshot_1.0.0_linux_amd64.zip")
        self.assertIn("which is not a file this script knows", self.refusal(odd))

    def test_a_platform_named_twice_is_refused(self):
        self.use(honest())
        twice = FORMULA.replace("chartshot_1.0.0_linux_amd64.tar.gz", "chartshot_1.0.0_linux_arm64.tar.gz")
        self.assertIn("linux/arm64 is named twice", self.refusal(twice))

    def test_an_archive_whose_version_is_not_its_tag_is_refused(self):
        """v1.0.0/chartshot_0.9.0_... is a formula somebody edited halfway."""
        self.use(honest())
        odd = FORMULA.replace("v1.0.0/chartshot_1.0.0_darwin_arm64", "v1.0.0/chartshot_0.9.0_darwin_arm64")
        self.assertIn("names chartshot_0.9.0_darwin_arm64.tar.gz under v1.0.0", self.refusal(odd))

    def test_an_older_release_is_refused_before_anything_is_fetched(self):
        """A release workflow run again on an old tag asks for exactly this."""
        stub = self.use(honest())
        with self.assertRaises(bump.Refused) as caught:
            bump.plan(self.formula, "v0.9.9", REPO)
        self.assertIn("chartshot.rb points at v1.0.0, which is newer than v0.9.9", str(caught.exception))
        self.assertIn("A bump never moves a formula back", str(caught.exception))
        self.assertEqual(stub.urls, [], "a downgrade fetched before it was refused")
        self.assertEqual(self.formula.read_text(), FORMULA)

    def test_versions_compare_as_numbers_in_every_component(self):
        """v0.2.10 after v0.2.9 is the row a string comparison gets backwards."""
        rows = [
            # (the formula's tag, the tag asked for, refused)
            ("1.0.0", "0.9.9", True),
            ("1.2.0", "1.1.9", True),
            ("1.1.2", "1.1.1", True),
            ("0.2.10", "0.2.9", True),
            ("0.2.9", "0.2.10", False),
            ("0.10.0", "0.9.0", True),
            ("0.9.0", "0.10.0", False),
            ("9.0.0", "10.0.0", False),
            ("1.0.0", "1.0.0", False),
        ]
        for have, want, refused in rows:
            with self.subTest(have=have, want=want):
                self.formula.write_text(FORMULA.replace("1.0.0", have))
                published = [bump.archive(want, o, a) for o, a in bump.PLATFORMS]
                self.use({n: digest(n) for n in published})
                if refused:
                    with self.assertRaises(bump.Refused) as caught:
                        bump.plan(self.formula, f"v{want}", REPO)
                    self.assertIn(f"points at v{have}, which is newer than v{want}", str(caught.exception))
                else:
                    text, _ = bump.plan(self.formula, f"v{want}", REPO)
                    self.assertIn(f"/download/v{want}/chartshot_{want}_linux_amd64.tar.gz", text)

    def test_one_file_already_newer_is_enough_to_refuse(self):
        """Four URLs that disagree are odd; the newest of them is the one that counts."""
        self.use(honest())
        mixed = FORMULA.replace("v1.0.0/chartshot_1.0.0_linux_arm64", "v3.0.0/chartshot_3.0.0_linux_arm64")
        self.assertIn("points at v3.0.0, which is newer than v2.0.0", self.refusal(mixed))

    def test_a_formula_on_a_tag_that_is_not_a_release_is_refused(self):
        self.use(honest())
        odd = FORMULA.replace("v1.0.0/chartshot_1.0.0_darwin_amd64", "v1.0.0-rc.1/chartshot_1.0.0-rc.1_darwin_amd64")
        self.assertIn(
            "line 7 points at v1.0.0-rc.1, which is not a release tag, so which is newer cannot be told",
            self.refusal(odd),
        )

    def test_it_rewrites_all_four_and_nothing_else(self):
        self.use(honest())
        text, changed = bump.plan(self.formula, "v2.0.0", REPO)
        self.assertEqual([asset for asset, _, _ in changed], ASSETS)
        self.assertNotIn("1.0.0", text)
        self.assertNotIn(ZERO, text)

        def rest(s):
            return [l for l in s.splitlines() if "url " not in l and "sha256 " not in l]

        self.assertEqual(rest(text), rest(FORMULA))

    def test_every_url_keeps_its_own_digest(self):
        """A rewrite that gave darwin's URL linux's digest would install nothing that runs."""
        self.use(honest())
        lines = bump.plan(self.formula, "v2.0.0", REPO)[0].splitlines()
        urls = [i for i, l in enumerate(lines) if "url " in l]
        self.assertEqual(len(urls), 4)
        for i in urls:
            name = lines[i].rsplit("/", 1)[1].rstrip('"')
            self.assertEqual(lines[i].strip(), f'url "{BASE}/{name}"')
            self.assertEqual(lines[i + 1].strip(), f'sha256 "{digest(name)}"')

    def test_each_platform_keeps_its_place(self):
        """The arm branch has to get the arm archive, whatever order a release lists them in."""
        self.use(dict(reversed(list(honest().items()))))
        lines = bump.plan(self.formula, "v2.0.0", REPO)[0].splitlines()
        named = [l.rsplit("/", 1)[1].rstrip('"') for l in lines if "url " in l]
        self.assertEqual(named, ASSETS)

    def test_each_digest_is_hashed_from_the_url_the_formula_will_carry(self):
        stub = self.use(honest())
        bump.plan(self.formula, "v2.0.0", REPO)
        self.assertEqual(stub.urls, [f"{BASE}/checksums.txt"] + [f"{BASE}/{a}" for a in ASSETS])

    def test_it_saves_every_file_it_hashed_for_the_provenance_check(self):
        """verify-provenance.py asks gh about the saved copies, not the URLs."""
        self.use(honest())
        bump.plan(self.formula, "v2.0.0", REPO)
        for asset in ASSETS:
            saved = self.downloads / asset
            self.assertTrue(saved.is_file(), f"{asset} was not saved")
            self.assertEqual(saved.read_bytes(), body(asset))

    def test_without_the_variable_it_saves_into_dist_where_the_verify_step_looks(self):
        """bump-formula.yml runs verify-provenance.py with its default, dist."""
        self.use(honest())
        os.environ.pop("CHARTSHOT_DOWNLOAD_DIR", None)
        with contextlib.chdir(self.formula.parent):
            bump.plan(self.formula, "v2.0.0", REPO)
        self.assertTrue((self.formula.parent / "dist" / "chartshot_2.0.0_linux_amd64.tar.gz").is_file())


class MainTest(unittest.TestCase):
    """The command line: what it refuses, what it writes, and what a re-run does."""

    def setUp(self):
        scratch = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.formula = scratch / "chartshot.rb"
        self.formula.write_text(FORMULA)
        self.outputs = scratch / "outputs"
        self.addCleanup(setattr, bump, "fetch", bump.fetch)
        bump.fetch = Stub(honest())
        self.enterContext(
            unittest.mock.patch.dict(
                os.environ,
                {"GITHUB_OUTPUT": str(self.outputs), "CHARTSHOT_DOWNLOAD_DIR": str(scratch / "downloads")},
            )
        )

    def run_main(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = bump.main(["--formula", str(self.formula), *args])
        return code, out.getvalue(), err.getvalue()

    def emitted(self):
        return dict(l.split("=", 1) for l in self.outputs.read_text().splitlines())

    def test_a_prerelease_is_refused(self):
        code, _, err = self.run_main("--tag", "v2.0.0-rc.1")
        self.assertEqual(code, 2)
        self.assertIn("v2.0.0-rc.1 is not a release tag", err)
        self.assertEqual(self.formula.read_text(), FORMULA)

    def test_a_refusal_exits_1_and_writes_nothing(self):
        bump.fetch = Stub({})
        code, _, err = self.run_main("--tag", "v2.0.0")
        self.assertEqual(code, 1)
        self.assertIn("refused: checksums.txt held no digests", err)
        self.assertEqual(self.formula.read_text(), FORMULA)

    def test_it_writes_the_formula_and_says_so(self):
        code, out, _ = self.run_main("--tag", "v2.0.0")
        self.assertEqual(code, 0)
        self.assertIn("chartshot.rb now points at 2.0.0", out)
        self.assertIn(f'url "{BASE}/chartshot_2.0.0_linux_amd64.tar.gz"', self.formula.read_text())
        self.assertEqual(self.emitted(), {"version": "2.0.0", "changed": "true"})

    def test_check_says_and_writes_nothing(self):
        code, out, _ = self.run_main("--tag", "v2.0.0", "--check")
        self.assertEqual(code, 0)
        self.assertIn("--check: the formula is unchanged on disk", out)
        self.assertEqual(self.formula.read_text(), FORMULA)
        self.assertEqual(self.emitted()["changed"], "true")

    def test_a_second_run_has_nothing_to_do(self):
        self.run_main("--tag", "v2.0.0")
        written = self.formula.read_text()
        self.outputs.unlink()
        code, out, _ = self.run_main("--tag", "v2.0.0")
        self.assertEqual(code, 0)
        self.assertIn("chartshot.rb already points at 2.0.0; nothing to do", out)
        self.assertEqual(self.formula.read_text(), written)
        self.assertEqual(self.emitted(), {"version": "2.0.0", "changed": "false"})

    def test_an_older_tag_after_a_newer_one_exits_1_and_writes_nothing(self):
        """v2.0.0 is out and the formula has it; then v1.0.0 is announced again."""
        self.run_main("--tag", "v2.0.0")
        written = self.formula.read_text()
        self.outputs.unlink()
        code, out, err = self.run_main("--tag", "v1.0.0")
        self.assertEqual(code, 1)
        self.assertIn("refused: chartshot.rb points at v2.0.0, which is newer than v1.0.0", err)
        self.assertEqual(out, "")
        self.assertEqual(self.formula.read_text(), written)
        self.assertFalse(self.outputs.exists(), "a refused bump reported outputs to the workflow")


class FetchTest(unittest.TestCase):
    """A network failure is a refusal that names the URL, not a traceback."""

    def refusal(self, error):
        with unittest.mock.patch.object(bump.urllib.request, "urlopen", side_effect=error):
            with self.assertRaises(bump.Refused) as caught:
                bump.fetch(f"{BASE}/checksums.txt")
        return str(caught.exception)

    def test_a_missing_file_is_refused(self):
        error = urllib.error.HTTPError(f"{BASE}/checksums.txt", 404, "Not Found", None, None)
        self.assertIn("checksums.txt answered 404 Not Found", self.refusal(error))

    def test_an_unreachable_host_is_refused(self):
        self.assertIn("could not be reached: no route", self.refusal(urllib.error.URLError("no route")))


if __name__ == "__main__":
    unittest.main()
