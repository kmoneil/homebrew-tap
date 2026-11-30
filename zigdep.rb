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
      url "https://github.com/kmoneil/zigdep/releases/download/v0.1.0/zigdep-darwin-arm64"
      sha256 "a6e7b0ee8c1781fdf6df8f8774e215c76d2b24a9293daea8b332c8a140540614"
    else
      url "https://github.com/kmoneil/zigdep/releases/download/v0.1.0/zigdep-darwin-amd64"
      sha256 "3c1f80046b0c20724db568e371e15b14bd1383c9faee8072f011f1dfd8ac4291"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/kmoneil/zigdep/releases/download/v0.1.0/zigdep-linux-arm64"
      sha256 "63835a9db8b25d01e1d59eb1f426f33a79382ebd23ad5cee827bd30fa4e2163d"
    else
      url "https://github.com/kmoneil/zigdep/releases/download/v0.1.0/zigdep-linux-amd64"
      sha256 "dcfc170250561a58f78ea154f42dc0573c1c3e1ba9a9fc55f3a09bcf8fecbbae"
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
