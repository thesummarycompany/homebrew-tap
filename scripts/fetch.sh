#!/bin/sh
# Downloads a version of the npm package and checks it against npm's own checksum.
#
#   scripts/fetch.sh 1.2.3 summate-1.2.3.tgz
set -eu

version=$1
file=$2
registry=${SUMMATE_REGISTRY:-https://registry.npmjs.org}
curl -fsSL --retry 3 -o "$file" "$registry/summate/-/summate-$version.tgz"
expected=$(curl -fsSL --retry 3 "$registry/summate" |
  jq -er --arg v "$version" '.versions[$v].dist.integrity')
actual=sha512-$(openssl dgst -sha512 -binary "$file" | openssl base64 -A)
[ "$actual" = "$expected" ] || { echo "$file doesn't match npm's checksum" >&2; exit 1; }
