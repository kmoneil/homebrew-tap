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
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.4/platen_0.1.4_darwin_arm64.tar.gz"
      sha256 "54cb3833341372fa36791ee8fade574badcdf1aa05d8ec161e45a66b07df1435"
    else
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.4/platen_0.1.4_darwin_amd64.tar.gz"
      sha256 "9a4a2a019f6f931b1ab88386fd75aed12f05fc73927dabbb60a6372dcc62abcb"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.4/platen_0.1.4_linux_arm64.tar.gz"
      sha256 "d5269b95acb0e8ab49a5caaf6d50abd1fa0d4449d4faa0278a5a56c419524905"
    else
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.4/platen_0.1.4_linux_amd64.tar.gz"
      sha256 "cdd9a37f8feb448eb4147f556c901b3664b7546d2e6b370da2c0955acf07fd5e"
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
