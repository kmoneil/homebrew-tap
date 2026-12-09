# kmoneil/homebrew-tap

A Homebrew tap for the tools in this account.

```console
$ brew tap kmoneil/tap
```

## Formulae

### `jr`

A Jira client whose output is a versioned contract, built for scripts and agents
first and humans second. [kmoneil/jr](https://github.com/kmoneil/jr).

```console
$ brew install kmoneil/tap/jr
$ jr version
```

It installs three things: the **full** profile's `jr`, its shell completions
for bash, zsh and fish, and its agent skill. The next step is `jr auth login`,
which [getting started](https://github.com/kmoneil/jr/blob/main/docs/getting-started.md)
walks through, token and all.

**The skill** is written at install by the binary the formula installs, with
`jr skill --dir`, so it always describes the binary you have. Homebrew does not
write into your home directory, so link it once, into the cross-agent folder
(`~/.agents/skills`, read by Codex, Cursor, Gemini CLI and most other loaders)
and into Claude Code's:

```console
$ mkdir -p ~/.agents/skills ~/.claude/skills
$ rm -rf ~/.agents/skills/jr ~/.claude/skills/jr
$ ln -s "$(brew --prefix)/opt/jr/share/jr/skill" ~/.agents/skills/jr
$ ln -s "$(brew --prefix)/opt/jr/share/jr/skill" ~/.claude/skills/jr
$ readlink ~/.claude/skills/jr
/opt/homebrew/opt/jr/share/jr/skill
```

The `rm` clears what an earlier install left there, a folder from
`jr skill --dir` or a copy: `ln -s` onto a folder puts the link inside it and
says nothing. `readlink` prints the skill's path under your Homebrew prefix;
if it prints nothing, the link is not there. From then on every `brew upgrade`
moves the skill with the binary.

**The other profiles.** Every release also carries `jr-agent`, `jr-reader` and
`jr-ci`, which are the same tool with capabilities compiled out rather than
switched off, and those are fetched as archives from
[the releases page](https://github.com/kmoneil/jr/releases) rather than through
this tap. `jr-reader` is the one to hand an agent: it cannot change anything in
Jira, because it does not contain the code that could.

**On Windows**, jr is in [kmoneil/scoop-bucket](https://github.com/kmoneil/scoop-bucket)
rather than here: `scoop install kmoneil/jr`, with the skill written into
`~\.agents\skills\jr` and `~\.claude\skills\jr` for you.

Installing through Homebrew also sidesteps macOS Gatekeeper. `brew` fetches with
`curl`, which never attaches `com.apple.quarantine`, so the released binaries do
not need an Apple Developer ID signature to run. Downloading the same tarball
through a browser does attach it, and
[the troubleshooting guide](https://github.com/kmoneil/jr/blob/main/docs/troubleshooting.md#it-will-not-start)
covers that case.

### `hunk`

A transactional multi-file text editor for coding agents: every edit must match
exactly as many times as it claims, or nothing is written.
[kmoneil/hunk](https://github.com/kmoneil/hunk).

```console
$ brew install kmoneil/tap/hunk
$ hunk --version
```

The full name is not optional here. Homebrew core has an unrelated formula
called `hunk`, a diff viewer, and `brew install hunk` installs that one. The two
cannot be installed at once.

The formula also installs hunk's agent skill, from the same release as the
binary. Homebrew does not write into your home directory, so link it once,
into the cross-agent folder (`~/.agents/skills`, read by Codex, Cursor, Gemini
CLI and most other loaders) and into Claude Code's:

```console
$ mkdir -p ~/.agents/skills ~/.claude/skills
$ rm -rf ~/.agents/skills/hunk ~/.claude/skills/hunk
$ ln -s "$(brew --prefix)/opt/hunk/share/hunk/skill" ~/.agents/skills/hunk
$ ln -s "$(brew --prefix)/opt/hunk/share/hunk/skill" ~/.claude/skills/hunk
$ readlink ~/.claude/skills/hunk
/opt/homebrew/opt/hunk/share/hunk/skill
```

The `rm` clears what an earlier install left there, a folder from
`make install` in a clone: `ln -s` onto a folder puts the link inside it and
says nothing. `readlink` prints the skill's path under your Homebrew prefix;
if it prints nothing, the link is not there. From then on every `brew upgrade`
moves the skill with the binary.

### `zigvet`

Things Zig compiles that are wrong: code the Zig compiler accepts in every
build mode that is almost certainly a bug, such as a pointer into stack memory
that outlives the function that made it.
[kmoneil/zigvet](https://github.com/kmoneil/zigvet).

```console
$ brew install kmoneil/tap/zigvet
$ zigvet --version
```

It installs one binary, the release's own for your platform. To run zigvet
as a `zig build lint` step instead, a project fetches it as a Zig package;
its README has [the step](https://github.com/kmoneil/zigvet#use-it-in-a-build).

### `gnarl`

Per-function complexity for Zig: cyclomatic and cognitive complexity, logical
lines, nesting and parameters, each explained construct by construct, with the
lines worth lifting out and a `--check` that holds the line in CI.
[kmoneil/gnarl](https://github.com/kmoneil/gnarl).

```console
$ brew install kmoneil/tap/gnarl
$ gnarl --version
```

It installs one binary, the release's own for your platform. `gnarl skill`
prints the guide an AI agent needs to use it, and `gnarl skill --install <dir>`
writes it where the agent reads skills.

### `yaml`

Check YAML files with the line and column of each error, read a value out of
one by path, and convert YAML to JSON and back, with the yaml.zig library: all
of YAML 1.2.2, safe on files you did not write.
[kmoneil/yaml.zig](https://github.com/kmoneil/yaml.zig).

```console
$ brew install kmoneil/tap/yaml
$ yaml --version
```

It installs two things: the release's own binary for your platform, and its
agent skill.

**The skill** is written at install by the binary the formula installs, with
`yaml skill --install`, so it always describes the binary you have. It is a
short `SKILL.md` that has the agent run `yaml skill` for the guide itself.
Homebrew does not write into your home directory, so link it once, into the
cross-agent folder (`~/.agents/skills`, read by Codex, Cursor, Gemini CLI and
most other loaders) and into Claude Code's:

```console
$ mkdir -p ~/.agents/skills ~/.claude/skills
$ rm -rf ~/.agents/skills/yaml ~/.claude/skills/yaml
$ ln -s "$(brew --prefix)/opt/yaml/share/yaml/skill" ~/.agents/skills/yaml
$ ln -s "$(brew --prefix)/opt/yaml/share/yaml/skill" ~/.claude/skills/yaml
$ readlink ~/.claude/skills/yaml
/opt/homebrew/opt/yaml/share/yaml/skill
```

The `rm` clears what an earlier install left there, a folder from
`yaml skill --install`: `ln -s` onto a folder puts the link inside it and says
nothing. `readlink` prints the skill's path under your Homebrew prefix; if it
prints nothing, the link is not there. From then on every `brew upgrade` moves
the skill with the binary.

### `zigdep`

Finds uses of names Zig has deprecated or removed in your code, and says what
to use instead, read from the standard library of the Zig you build with.
[kmoneil/zigdep](https://github.com/kmoneil/zigdep).

```console
$ brew install kmoneil/tap/zigdep
$ zigdep --version
```

It installs one binary, the release's own for your platform. `zigdep skill`
prints the guide an AI agent needs to use it, and `zigdep skill --install <dir>`
writes it where the agent reads skills.

### `chartshot`

Draws a chart described in JSON as a PNG or SVG file, or as a link that draws
it wherever it is opened, through [charts.littleguy.dev](https://charts.littleguy.dev).
[kmoneil/chartshot-cli](https://github.com/kmoneil/chartshot-cli).

```console
$ brew install kmoneil/tap/chartshot
$ chartshot examples bar > option.json
$ chartshot render option.json -o chart.png
```

It installs the release's binary for your platform and its agent skill: a
`SKILL.md` written at install by the binary itself, with `chartshot skill
--install`, that has the agent run `chartshot skill` for the guide to the
chartshot it has. Homebrew does not write into your home directory, so link it
once, into the cross-agent folder and into Claude Code's:

```console
$ mkdir -p ~/.agents/skills ~/.claude/skills
$ rm -rf ~/.agents/skills/chartshot ~/.claude/skills/chartshot
$ ln -s "$(brew --prefix)/opt/chartshot/share/chartshot/skill" ~/.agents/skills/chartshot
$ ln -s "$(brew --prefix)/opt/chartshot/share/chartshot/skill" ~/.claude/skills/chartshot
$ readlink ~/.claude/skills/chartshot
/opt/homebrew/opt/chartshot/share/chartshot/skill
```

As with jr's, the `rm` clears what an earlier install left there, and from then
on every `brew upgrade` moves the skill with the binary. On Windows, chartshot
is in [kmoneil/scoop-bucket](https://github.com/kmoneil/scoop-bucket):
`scoop install kmoneil/chartshot`.

### `platen`

Makes a PDF from HTML and CSS, or from a Liquid template and the JSON data
that fills it, through [pdf.littleguy.dev](https://pdf.littleguy.dev).
[kmoneil/platen-cli](https://github.com/kmoneil/platen-cli).

```console
$ brew install kmoneil/tap/platen
$ platen examples invoice -d invoice
$ platen validate invoice
$ platen render invoice
```

It installs the release's binary for your platform and its agent skill: a
`SKILL.md` written at install by the binary itself, with `platen skill
--install`, that has the agent run `platen skill` for the guide to the platen
it has. Homebrew does not write into your home directory, so link it once,
into the cross-agent folder and into Claude Code's:

```console
$ mkdir -p ~/.agents/skills ~/.claude/skills
$ rm -rf ~/.agents/skills/platen ~/.claude/skills/platen
$ ln -s "$(brew --prefix)/opt/platen/share/platen/skill" ~/.agents/skills/platen
$ ln -s "$(brew --prefix)/opt/platen/share/platen/skill" ~/.claude/skills/platen
$ readlink ~/.claude/skills/platen
/opt/homebrew/opt/platen/share/platen/skill
```

As with chartshot's, the `rm` clears what an earlier install left there, and
from then on every `brew upgrade` moves the skill with the binary. On
Windows, platen is in [kmoneil/scoop-bucket](https://github.com/kmoneil/scoop-bucket):
`scoop install kmoneil/platen`.

### `gcp-cli`

An LLM-native Google Cloud CLI. [kmoneil/gcp-cli](https://github.com/kmoneil/gcp-cli).

```console
$ brew install kmoneil/tap/gcp-cli
```

## How it stays current

Each jr, hunk, zigvet, gnarl, yaml, zigdep, chartshot and platen release tells
this repository that it exists, with a `jr-released`, `hunk-released`,
`zigvet-released`, `gnarl-released`, `yaml-released`, `zigdep-released`,
`chartshot-released` or `platen-released` dispatch, and that
formula's `bump-*.yml` runs the jobs every formula shares, in
`bump-formula.yml`:

1. rewrite the formula's URLs and digests, reading each digest from the
   release's own manifest and re-deriving it from the file downloaded from the
   URL the formula will carry;
2. verify that every file the formula names carries build provenance from its
   release workflow, built from the tag, on a runner GitHub hosts;
3. commit that to a branch, and audit, install and test the branch on a macOS
   runner, where the installed binary has to report the version asked for;
4. only then fast-forward `main`.

A failed bump keeps its branch as the evidence, and `main` keeps the previous
release. `brew.yml` audits, installs and tests every formula on every change.

Both lean on macOS runners, and GitHub sometimes has none to give: a job
waits about 15 minutes, then ends cancelled with no step run. `rerun.yml`
re-runs the failed jobs of a brew or bump run whose every failure is that,
up to four times, and leaves any other failure alone.

## A note on layout

The formulae sit at the repository root rather than in a `Formula/` directory.
That is deliberate and it matters: Homebrew resolves a tap's formula directory
as the first of `Formula/`, `HomebrewFormula/`, or the repository root that
exists. Creating `Formula/` while any formula is still at the root would make
the root ones invisible, so moving them is one change that moves all of them.
