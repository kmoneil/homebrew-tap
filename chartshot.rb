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
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.3.1/chartshot_0.3.1_darwin_arm64.tar.gz"
      sha256 "442d08530ee56594d08e6ab59bebcd330683ac5846e9fc3888322bb9dd3956e9"
    else
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.3.1/chartshot_0.3.1_darwin_amd64.tar.gz"
      sha256 "671308b1442c9c4d0fe4db6114cac21f7c953998575bd0c8477df614ee2a706f"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.3.1/chartshot_0.3.1_linux_arm64.tar.gz"
      sha256 "61b0b10d8174ae2ef1fce5e4431087844a28adaa13fc36ada0af0342bae53a51"
    else
      url "https://github.com/kmoneil/chartshot-cli/releases/download/v0.3.1/chartshot_0.3.1_linux_amd64.tar.gz"
      sha256 "b46f580e46bb6e8437c523bfa30cc6595aaa388a683fcbfcad8f4feb24e87e17"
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
