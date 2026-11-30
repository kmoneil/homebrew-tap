class Zigdep < Formula
  desc "Finds uses of names Zig has deprecated or removed, with what to use instead"
  homepage "https://github.com/kmoneil/zigdep"
  license "Apache-2.0"

  # No `version` stanza. Homebrew scans it out of the release URL's
  # /releases/download/vX.Y.Z/ segment, and `brew audit` refuses a declaration
  # that agrees with what it already scanned.

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/zigdep/releases/download/v0.2.0/zigdep-darwin-arm64"
      sha256 "ff1c5008988e4062f3cbcfb654793f3a9fab71e753db5fb7bcf00dfaa304694f"
    else
      url "https://github.com/kmoneil/zigdep/releases/download/v0.2.0/zigdep-darwin-amd64"
      sha256 "f80e99c67d9f2a75dba17b39f58a35af1d2dc38272def4b4100b7c6fa9364224"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/zigdep/releases/download/v0.2.0/zigdep-linux-arm64"
      sha256 "38b89d8b19a4e240b533bdd34e8798291feea7e0af9a4d9aec51be791c6d6158"
    else
      url "https://github.com/kmoneil/zigdep/releases/download/v0.2.0/zigdep-linux-amd64"
      sha256 "deaffbc3ccbac184835af3d839c736aec0bf1a120dbd663e4783dc1e26784ff0"
    end
  end

  def install
    # A release asset is a bare binary, and Homebrew keeps the mode curl gave
    # it, 0644. The cleaner then settles each file in bin on 0555 or 0444 by
    # whether it is already executable, so without this it installs as 0444.
    os = OS.mac? ? "darwin" : "linux"
    arch = Hardware::CPU.arm? ? "arm64" : "amd64"
    binary = "zigdep-#{os}-#{arch}"
    chmod 0755, binary
    bin.install binary => "zigdep"
  end

  test do
    # The version build.zig.zon gave the release, which has to be the version
    # this formula claims to have installed.
    assert_equal "zigdep #{version}", shell_output("#{bin}/zigdep --version").chomp

    # What the tool is for, with no network and no Zig installed: --zig judges
    # the code against a release of the history zigdep embeds, which needs no
    # standard library. A name Zig 0.17.1 deprecated is reported with what to
    # write instead, exit 1, and the same code written with that is not.
    (testpath/"old.zig").write <<~ZIG
      const std = @import("std");

      pub fn f(text: []const u8) ?usize {
          return std.mem.indexOf(u8, text, "a");
      }
    ZIG
    output = shell_output("#{bin}/zigdep --zig 0.17.1 #{testpath}/old.zig", 1)
    assert_match(/old\.zig:4:\d+: deprecated: std\.mem\.indexOf, use std\.mem\.find/, output)

    (testpath/"new.zig").write <<~ZIG
      const std = @import("std");

      pub fn f(text: []const u8) ?usize {
          return std.mem.find(u8, text, "a");
      }
    ZIG
    assert_empty shell_output("#{bin}/zigdep --zig 0.17.1 #{testpath}/new.zig")
  end
end
