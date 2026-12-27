#!/bin/sh
# Points the Homebrew formula and the Scoop manifest at a version.
#
#   scripts/update.sh 1.2.3 summate-1.2.3.tgz out/SHA256SUMS
set -eu

version=$1
package=$2
sums=$3
root=$(cd "$(dirname "$0")/.." && pwd)
echo "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "Odd version: $version" >&2; exit 1; }

package_sum=$(openssl dgst -sha256 -r "$package" | cut -d ' ' -f 1)
windows_sum=$(awk '$2 == "summate-windows-x64.zip" { print $1 }' "$sums")
for sum in "$package_sum" "$windows_sum"; do
  [ ${#sum} -eq 64 ] || { echo "A checksum is missing" >&2; exit 1; }
done

formula=$root/Formula/summate.rb
# The old bottle goes too. bottle.sh adds the new one.
sed -E \
  -e '/^  bottle do$/,/^  end$/d' \
  -e "s|^  url \".*\"|  url \"https://registry.npmjs.org/summate/-/summate-$version.tgz\"|" \
  -e "s|^  sha256 \".*\"|  sha256 \"$package_sum\"|" \
  "$formula" | cat -s >"$formula.new"
mv "$formula.new" "$formula"

manifest=$root/bucket/summate.json
jq --indent 4 --arg v "$version" --arg sum "$windows_sum" '
  .version = $v
  | .architecture["64bit"].hash = $sum
  | .architecture["64bit"].url =
      "https://github.com/thesummarycompany/homebrew-tap/releases/download/v\($v)/summate-windows-x64.zip"
' "$manifest" >"$manifest.new"
mv "$manifest.new" "$manifest"
