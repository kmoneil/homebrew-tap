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
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.3/platen_0.1.3_darwin_arm64.tar.gz"
      sha256 "7dd5d335603391c8e29255ab37021051e106f8bbe265543aeb4f5520bab68c56"
    else
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.3/platen_0.1.3_darwin_amd64.tar.gz"
      sha256 "9b4a6992dbf68c95919bdbb3587ec7920df6262db759ca1f5e67aa2a041dfa26"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.3/platen_0.1.3_linux_arm64.tar.gz"
      sha256 "c1b52e5e96df53d1cd16cee2a77d2107f3768dcf4a3ea4f8b3888a88bd6071a3"
    else
      url "https://github.com/kmoneil/platen-cli/releases/download/v0.1.3/platen_0.1.3_linux_amd64.tar.gz"
      sha256 "f79f53603386c1f69cc43b130410759d8f5bfad265f31504d52c689895063794"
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
