class Chartshot < Formula
  desc "Charts from JSON as PNG, SVG or a link, drawn by charts.littleguy.dev"
  homepage "https://github.com/kmoneil/chartshot-cli"
  license "Apache-2.0"

  # No `version` stanza: Homebrew scans it out of the release URL, as jr.rb
  # says, and `brew audit` refuses one that repeats it.

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.4.6/chartshot_0.4.6_darwin_arm64.tar.gz"
      sha256 "89caba580d27e68b7ef99c6452cd7c04b6c4b55d10b129474d65e718b166bf3f"
    else
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.4.6/chartshot_0.4.6_darwin_amd64.tar.gz"
      sha256 "e5e44b66c66369a459b5841137763ebe03ab4f3c6da3bc2ce7736524010fa31c"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.4.6/chartshot_0.4.6_linux_arm64.tar.gz"
      sha256 "e60388bc9cc09e5eed322de78193a7ce475425eb072a7f24f205caa7397c5873"
    else
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.4.6/chartshot_0.4.6_linux_amd64.tar.gz"
      sha256 "c13a4b5b0ef684dd44b5290ed021d4c043060a41ee9413bdb1c0cf4d4330c4d0"
    end
  end

  def install
    bin.install "chartshot"

    # Apache 2.0 section 4(d): the NOTICE travels with the distribution.
    prefix.install "LICENSE", "NOTICE"
    doc.install "README.md"

    # The agent skill, written by the binary just installed: a SKILL.md that
    # has the agent run `chartshot skill`, which prints the guide for the
    # binary it has. `skill --install DIR` writes DIR/chartshot/SKILL.md; it is
    # moved to share/chartshot/skill, where the other formulae here keep theirs.
    system bin/"chartshot", "skill", "--install", buildpath/"skills"
    pkgshare.install buildpath/"skills/chartshot" => "skill"
  end

  def caveats
    <<~EOS
      chartshot's agent skill is installed at:
        #{opt_pkgshare}/skill
      Homebrew does not write into your home directory, so link it once into
      the cross-agent folder (Codex, Cursor, Gemini CLI and most others read
      it) and into Claude Code's; every upgrade then moves both with the
      binary. The rm clears what an earlier install left there, since ln -s
      onto a folder puts the link inside it and says nothing:
        mkdir -p ~/.agents/skills ~/.claude/skills
        rm -rf ~/.agents/skills/chartshot ~/.claude/skills/chartshot
        ln -s #{opt_pkgshare}/skill ~/.agents/skills/chartshot
        ln -s #{opt_pkgshare}/skill ~/.claude/skills/chartshot
      Then readlink ~/.claude/skills/chartshot prints the path above; if it
      prints nothing, the link is not there.
    EOS
  end

  test do
    # The same assertion the release workflow makes on every tag: the binary
    # says the version this formula claims to have installed.
    assert_match "chartshot #{version} (", shell_output("#{bin}/chartshot --version")

    # Needs no network: a working option to start from, built in, and the
    # exit status that says a file could not be read, with nothing sent.
    assert_match '"series"', shell_output("#{bin}/chartshot examples bar")
    assert_match "missing.json could not be read", shell_output("#{bin}/chartshot validate missing.json 2>&1", 2)

    # The skill: `skill --install` writes it, it is named chartshot, and the
    # one this formula installed is the one this binary writes.
    system bin/"chartshot", "skill", "--install", testpath
    written = (testpath/"chartshot/SKILL.md").read
    assert_match(/^name: chartshot$/, written)
    assert_equal written, (pkgshare/"skill/SKILL.md").read
  end
end
