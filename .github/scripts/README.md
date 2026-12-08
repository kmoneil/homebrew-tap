# Scripts

## `bump-jr.py`

Points `jr.rb` at a `kmoneil/jr` release: four URLs and four `sha256` lines,
and nothing else in the file.

```console
$ python3 .github/scripts/bump-jr.py --tag v0.13.2
$ python3 .github/scripts/bump-jr.py --tag v0.13.2 --check   # say, write nothing
```

It refuses rather than guesses. The formula must name exactly the four
platforms it knows, each `url` must have its `sha256` on the next line, every
archive must exist in the release, and **every digest is re-derived from the
archive downloaded from the URL the formula will carry** and compared with the
release's `checksums.txt`. Those two come from the same workflow, so agreeing
with the manifest alone is agreeing with one source twice; hashing the download
is what proves the bytes a user fetches are the bytes the manifest names.

Nothing is written until every check has passed, so a refusal leaves the
formula alone rather than half-edited. Re-running it on a formula that already
points at the tag does nothing and says so, which is what makes a re-run of the
release workflow harmless.

`test_bump_jr.py` covers the refusals, because a healthy release never produces
one and a check that cannot be made to fail is not a check. The workflow runs
these before it trusts the script:

```console
$ python3 -m unittest discover -s .github/scripts -p 'test_*.py' -v
```

The workflow that calls it is `.github/workflows/bump-jr.yml`, which runs the
jobs every formula shares, in `.github/workflows/bump-formula.yml`.

## `bump-hunk.py`

Points `hunk.rb` at a `kmoneil/hunk` release: a binary for each of four
platforms and the agent skill, five URLs and five `sha256` lines, and nothing
else in the file.

```console
$ python3 .github/scripts/bump-hunk.py --tag v0.2.8
$ python3 .github/scripts/bump-hunk.py --tag v0.2.8 --check   # say, write nothing
```

It refuses what `bump-jr.py` refuses, against the release's `SHA256SUMS`, and
it keeps nothing it downloads. `test_bump_hunk.py` serves each file different
bytes, so a digest that lands beside the wrong URL fails a test rather than
matching by accident. The workflow that calls it is
`.github/workflows/bump-hunk.yml`.

It also refuses to move the formula back. A tag older than the one `hunk.rb`
names is refused before anything is downloaded, compared as numbers, so
`v0.2.10` follows `v0.2.9`. The tag it already names is still the no-op above.
A dispatch can carry any tag, and a release run again on an old tag sends
that tag, so "the last one announced" is not "the newest". Going back on
purpose is a hand edit.

## `bump-zigvet.py`

Points `zigvet.rb` at a `kmoneil/zigvet` release: a binary for each of four
platforms, four URLs and four `sha256` lines, and nothing else in the file.

```console
$ python3 .github/scripts/bump-zigvet.py --tag v0.1.0
$ python3 .github/scripts/bump-zigvet.py --tag v0.1.0 --check   # say, write nothing
```

It is `bump-hunk.py` without the skill: the same refusals against the
release's `SHA256SUMS`, the same refusal to move the formula back, and
`test_bump_zigvet.py` serves each file different bytes in the same way. The
workflow that calls it is `.github/workflows/bump-zigvet.yml`.

## `bump-gnarl.py`

Points `gnarl.rb` at a `kmoneil/gnarl` release: a binary for each of four
platforms, four URLs and four `sha256` lines, and nothing else in the file.

```console
$ python3 .github/scripts/bump-gnarl.py --tag v0.1.0
$ python3 .github/scripts/bump-gnarl.py --tag v0.1.0 --check   # say, write nothing
```

It is `bump-zigvet.py` with gnarl's names: the same refusals against the
release's `SHA256SUMS`, the same refusal to move the formula back, and
`test_bump_gnarl.py` serves each file different bytes in the same way. The
workflow that calls it is `.github/workflows/bump-gnarl.yml`.

## `bump-yaml.py`

Points `yaml.rb` at a `kmoneil/yaml.zig` release of the `yaml` command: a
binary for each of four platforms, four URLs and four `sha256` lines, and
nothing else in the file.

```console
$ python3 .github/scripts/bump-yaml.py --tag v0.1.0
$ python3 .github/scripts/bump-yaml.py --tag v0.1.0 --check   # say, write nothing
```

It is `bump-gnarl.py` with yaml's names: the same refusals against the
release's `SHA256SUMS`, the same refusal to move the formula back, and
`test_bump_yaml.py` serves each file different bytes in the same way. The
workflow that calls it is `.github/workflows/bump-yaml.yml`.

## `bump-zigdep.py`

Points `zigdep.rb` at a `kmoneil/zigdep` release: a binary for each of four
platforms, four URLs and four `sha256` lines, and nothing else in the file.

```console
$ python3 .github/scripts/bump-zigdep.py --tag v0.1.0
$ python3 .github/scripts/bump-zigdep.py --tag v0.1.0 --check   # say, write nothing
```

It is `bump-gnarl.py` with zigdep's names: the same refusals against the
release's `SHA256SUMS`, the same refusal to move the formula back, and
`test_bump_zigdep.py` serves each file different bytes in the same way. The
workflow that calls it is `.github/workflows/bump-zigdep.yml`.

## `bump-chartshot.py`

Points `chartshot.rb` at a `kmoneil/chartshot-cli` release: an archive for each
of four platforms, four URLs and four `sha256` lines, and nothing else in the
file.

```console
$ python3 .github/scripts/bump-chartshot.py --tag v0.1.0
$ python3 .github/scripts/bump-chartshot.py --tag v0.1.0 --check   # say, write nothing
```

It is `bump-zigdep.py` for archives whose names carry the version
(`chartshot_0.1.0_darwin_arm64.tar.gz`), as jr's do, checked against the
release's `checksums.txt`: each URL's platform is read from the name it has,
the name it gets is written from the new version, and a name whose version is
not its URL's tag is refused. The same refusal to move the formula back, and
`test_bump_chartshot.py` serves each file different bytes in the same way. The
workflow that calls it is `.github/workflows/bump-chartshot.yml`.

## `bump-platen.py`

Points `platen.rb` at a `kmoneil/platen-cli` release: four URLs and four
`sha256` lines, and nothing else in the file.

```console
$ python3 .github/scripts/bump-platen.py --tag v0.1.0
$ python3 .github/scripts/bump-platen.py --tag v0.1.0 --check   # say, write nothing
```

It is `bump-chartshot.py` for platen's archives, which are named the same way
(`platen_0.1.0_darwin_arm64.tar.gz`), with the same checks and refusals, and
`test_bump_platen.py` is `test_bump_chartshot.py` for those names. The
workflow that calls it is `.github/workflows/bump-platen.yml`.

## `verify-provenance.py`

Checks that every file a formula names was built by the release workflow it
claims, before a bump is committed. The bump scripts prove the bytes behind
each URL are the bytes the release's manifest names, but the manifest comes
from the same workflow as the files, so that proves agreement and not origin.
This asks `gh attestation verify` about each file the bump downloaded and
requires all of: an attestation in the release's repository, signed by the
named workflow, built from the tag, on a runner GitHub hosts.

```console
$ python3 .github/scripts/bump-jr.py --tag v0.17.0 --check   # downloads into dist/
$ python3 .github/scripts/verify-provenance.py --formula jr.rb --repo kmoneil/jr \
    --workflow kmoneil/jr/.github/workflows/release.yml --tag v0.17.0
```

It runs when a formula's bump workflow names `attested-by`, which every one
does: `bump-jr.yml`, `bump-hunk.yml` (hunk's releases attest their files from
v0.3.8 on), `bump-zigvet.yml`, `bump-gnarl.yml`, `bump-yaml.yml`, `bump-zigdep.yml`, `bump-chartshot.yml` and `bump-platen.yml`. A formula naming no release file, or naming a
file the bump did not
download, is refused rather than passed. `test_verify_provenance.py` holds what
it asks gh and what it refuses. gh's own answers were checked against a real jr
release, where a tampered archive, the wrong tag and the wrong workflow each
fail.
