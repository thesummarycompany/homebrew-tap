class Summate < Formula
  desc "One brief from the newsletters, YouTube channels and blogs you follow"
  homepage "https://summate.io"
  url "https://registry.npmjs.org/summate/-/summate-0.1.0.tgz"
  sha256 "1ed25aa8afc9d40f81b53c782ef113082d2d281a0bd1c1721ef4250691260fe5"
  license :cannot_represent

  bottle do
    root_url "https://github.com/thesummarycompany/homebrew-tap/releases/download/v0.1.0"
    sha256 cellar: :any_skip_relocation, all: "5b467e2430f40bce559868f8cac5318a28bf96ff187165130ce2314c01c2232c"
  end

  depends_on "node"

  deny_network_access!

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    ENV["XDG_CONFIG_HOME"] = testpath
    assert_equal version.to_s, shell_output("#{bin}/summate --version").strip
    # Nobody is signed in here, so it has to say so and stop with its own exit code.
    assert_match "summate login", shell_output("#{bin}/summate list 2>&1", 4)
    assert_match "no command called", shell_output("#{bin}/summate nope 2>&1", 2)
  end
end
