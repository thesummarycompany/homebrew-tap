class Summate < Formula
  desc "One brief from the newsletters, YouTube channels and blogs you follow"
  homepage "https://summate.io"
  url "https://registry.npmjs.org/summate/-/summate-0.1.1.tgz"
  sha256 "7fa39bcf8626dced8ccc57b115e2cca9d439fe5678bc006cfa267c0c3173d1ad"
  license :cannot_represent

  bottle do
    root_url "https://github.com/thesummarycompany/homebrew-tap/releases/download/v0.1.1"
    sha256 cellar: :any_skip_relocation, all: "d1e299092a4da9767c3c0b2708cf91faa4808b90914146cee04710e4b33ca951"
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
