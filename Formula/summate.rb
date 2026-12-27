class Summate < Formula
  desc "One brief from the newsletters, YouTube channels and blogs you follow"
  homepage "https://summate.io"
  url "https://registry.npmjs.org/summate/-/summate-0.1.0.tgz"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"
  license :cannot_represent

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
