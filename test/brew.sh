#!/bin/sh
# Installs summate with Homebrew from this folder, tests it and removes it again.
#
#   test/brew.sh 1.2.3 out
#
# The bottle isn't released yet at this point, so Homebrew gets it from out/.
set -eu

version=$1
root=$(cd "$(dirname "$0")/.." && pwd)
out=$(cd "$2" && pwd)
tap=$(brew --repository)/Library/Taps/thesummarycompany/homebrew-tap
name=thesummarycompany/tap/summate

[ ! -e "$tap" ] || [ -n "${CI:-}" ] || { echo "The tap is already on this computer" >&2; exit 1; }
trap 'brew uninstall --force summate; brew untrust --formula "$name" || :; rm -rf "$tap"' EXIT
mkdir -p "$tap/Formula"
cp "$root/Formula/summate.rb" "$tap/Formula/"
# Installing by the full name does this by itself. Checking it doesn't.
brew trust --formula "$name"
brew audit --strict "$name"
brew style "$name"

sed "s|root_url \".*\"|root_url \"file://$out\"|" "$root/Formula/summate.rb" >"$tap/Formula/summate.rb"
brew install --force-bottle "$name"
brew test "$name"
EXPECT_VERSION=$version node "$root/test/smoke.mjs" "$(brew --prefix)/bin/summate"
