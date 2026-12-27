#!/bin/sh
# Makes the package Homebrew downloads (a "bottle") and adds it to the formula. Without
# one, Homebrew would build on each person's computer, which fails for anyone whose
# Xcode is older than their macOS. The same bottle works everywhere: it's one script.
#
#   scripts/bottle.sh 1.2.3 out
#
# Run it after update.sh. It needs brew, and installs summate from this folder.
set -eu

version=$1
root=$(cd "$(dirname "$0")/.." && pwd)
out=$(cd "$2" && pwd)
export HOMEBREW_NO_AUTO_UPDATE=1
address=https://github.com/thesummarycompany/homebrew-tap/releases/download/v$version

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tap=$(brew --repository)/Library/Taps/thesummarycompany/homebrew-tap
mkdir -p "$tap/Formula"
cp "$root/Formula/summate.rb" "$tap/Formula/summate.rb"

cd "$work"
brew install --build-bottle thesummarycompany/tap/summate
brew bottle --json --no-rebuild --root-url="$address" thesummarycompany/tap/summate
# Homebrew checks here that nothing inside depends on where it was built.
jq -e '[.[].bottle.cellar] == ["any_skip_relocation"]' ./*.json >/dev/null ||
  { echo "This bottle only works where it was built" >&2; exit 1; }

file=summate-$version.all.bottle.tar.gz
mv ./*.bottle.tar.gz "$out/$file"
sum=$(openssl dgst -sha256 -r "$out/$file" | cut -d ' ' -f 1)
awk -v address="$address" -v sum="$sum" '
  { print }
  /^  license / {
    print ""
    print "  bottle do"
    print "    root_url \"" address "\""
    print "    sha256 cellar: :any_skip_relocation, all: \"" sum "\""
    print "  end"
  }
' "$root/Formula/summate.rb" >"$work/formula"
cat "$work/formula" >"$root/Formula/summate.rb"
cp "$root/Formula/summate.rb" "$tap/Formula/summate.rb"
