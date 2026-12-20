class Platen < Formula
  desc "PDFs from HTML and CSS, or a template and its data, drawn by pdf.littleguy.dev"
  homepage "https://github.com/kmoneil/platen-cli"
  license "Apache-2.0"

  # No `version` stanza: Homebrew scans it out of the release URL, as jr.rb
  # says, and `brew audit` refuses one that repeats it.

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.5/platen_0.1.5_darwin_arm64.tar.gz"
      sha256 "6c86d888261d68e17734ee51b261243b0e71567f1ce0ce61dba37eda32cc46a2"
    else
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.5/platen_0.1.5_darwin_amd64.tar.gz"
      sha256 "0babd49ebaeae7523f5c7d9cbdda0fee9282051b5dda74f03fe1b8f9c90cf4cc"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.5/platen_0.1.5_linux_arm64.tar.gz"
      sha256 "27373083b6510f0ac03ead4cd104a0e3308e9f0a5feae1216a4d37b5e9af267c"
    else
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.5/platen_0.1.5_linux_amd64.tar.gz"
      sha256 "8fc274dd4b199d7dd339e5ce2e0f563ab820cbef89fcb1ec23028e660ef430c0"
    end
  end

  def install
    bin.install "platen"

    # Apache 2.0 section 4(d): the NOTICE travels with the distribution.
    prefix.install "LICENSE", "NOTICE"
    # The README opens with the picture in docs/, which the archive carries
    # beside it.
    doc.install "README.md", "docs"

    # The agent skill, written by the binary just installed: a SKILL.md that
    # has the agent run `platen skill`, which prints the guide for the
    # binary it has. `skill --install DIR` writes DIR/platen/SKILL.md; it is
    # moved to share/platen/skill, where the other formulae here keep theirs.
    system bin/"platen", "skill", "--install", buildpath/"skills"
    pkgshare.install buildpath/"skills/platen" => "skill"
  end

  def caveats
    <<~EOS
      platen's agent skill is installed at:
        #{opt_pkgshare}/skill
      Homebrew does not write into your home directory, so link it once into
      the cross-agent folder (Codex, Cursor, Gemini CLI and most others read
      it) and into Claude Code's; every upgrade then moves both with the
      binary. The rm clears what an earlier install left there, since ln -s
      onto a folder puts the link inside it and says nothing:
        mkdir -p ~/.agents/skills ~/.claude/skills
        rm -rf ~/.agents/skills/platen ~/.claude/skills/platen
        ln -s #{opt_pkgshare}/skill ~/.agents/skills/platen
        ln -s #{opt_pkgshare}/skill ~/.claude/skills/platen
      Then readlink ~/.claude/skills/platen prints the path above; if it
      prints nothing, the link is not there.
    EOS
  end

  test do
    # The same assertion the release workflow makes on every tag: the binary
    # says the version this formula claims to have installed.
    assert_match "platen #{version} (", shell_output("#{bin}/platen --version")

    # Needs no network: a request to start from, built in for when the server
    # cannot be asked, and the exit status that says a file could not be
    # read, with nothing sent.
    ENV["PLATEN_URL"] = "http://127.0.0.1:9"
    assert_match '"html"', shell_output("#{bin}/platen examples invoice 2>/dev/null")
    refused = shell_output("#{bin}/platen validate missing.json 2>&1", 2)
    assert_match "missing.json: no such file or directory", refused

    # The skill: `skill --install` writes it, it is named platen, and the
    # one this formula installed is the one this binary writes.
    system bin/"platen", "skill", "--install", testpath
    written = (testpath/"platen/SKILL.md").read
    assert_match(/^name: platen$/, written)
    assert_equal written, (pkgshare/"skill/SKILL.md").read
  end
end
