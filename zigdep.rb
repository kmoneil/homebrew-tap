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
      url "https://github.com/kmoneil/zigdep/releases/download/v0.3.1/zigdep-darwin-arm64"
      sha256 "1d88ffe044338f47d331c67a56850451eb16e567a6c66201d17adcb8de701ef1"
    else
      url "https://github.com/kmoneil/zigdep/releases/download/v0.3.1/zigdep-darwin-amd64"
      sha256 "0abd7051df493cf3a1b7d898633540aae3b8f3d7ffb3fa5af1779e2570e8ca06"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/zigdep/releases/download/v0.3.1/zigdep-linux-arm64"
      sha256 "926e7642b10721a36abd69f441875e405a19460f6a721bb3499a87839f92bc03"
    else
      url "https://github.com/kmoneil/zigdep/releases/download/v0.3.1/zigdep-linux-amd64"
      sha256 "73b0b2b81e81c3232d6a0db724078daaaa1b189e14d6d8378a4a7cde04782f3e"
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
