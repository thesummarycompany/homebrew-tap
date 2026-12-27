#!/bin/sh
# Builds the standalone programs from the npm package.
#
#   scripts/build.sh summate-1.2.3.tgz out [target...]
#
# Leaves one archive per system in out/, and SHA256SUMS. Needs bun and zip.
set -eu
export COPYFILE_DISABLE=1 # No Mac-only files in the archives.

package=$1
out=$2
shift 2
here=$(cd "$(dirname "$0")/.." && pwd)
# "baseline" programs also run on older Intel and AMD processors.
[ $# -gt 0 ] || set -- \
  darwin-arm64 darwin-x64 \
  linux-arm64 linux-x64 linux-arm64-musl linux-x64-musl \
  windows-x64

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$out"
out=$(cd "$out" && pwd)
tar -xzf "$package" -C "$work"
version=$(sed -n 's/^  "version": "\(.*\)",*$/\1/p' "$work/package/package.json")
[ -n "$version" ] || { echo "No version in $package" >&2; exit 1; }

build() {
  name=summate-$1
  case $1 in
    linux-x64-musl) bun_target=bun-linux-x64-baseline-musl ;;
    *-x64) bun_target=bun-$1-baseline ;;
    *) bun_target=bun-$1 ;;
  esac
  program=summate
  case $1 in windows-*) program=summate.exe ;; esac
  mkdir "$work/$name"
  # Run from an empty folder, and never read settings from the folder the person is in:
  # a .env or bunfig.toml there could change what the program does.
  (
    cd "$work/$name"
    bun build ../package/dist/summate.js --compile --target="$bun_target" \
      --no-compile-autoload-dotenv --no-compile-autoload-bunfig \
      --no-compile-autoload-tsconfig --no-compile-autoload-package-json \
      --outfile "$program" >"$work/$name.log" 2>&1 || { cat "$work/$name.log" >&2; exit 1; }
    cp ../package/LICENSE LICENSE
    cp "$here/THIRD-PARTY.md" THIRD-PARTY.md
    rm -f "$out/$name.zip" "$out/$name.tar.gz"
    case $1 in
      windows-*) zip -q "$out/$name.zip" "$program" LICENSE THIRD-PARTY.md ;;
      *) tar --numeric-owner -czf "$out/$name.tar.gz" "$program" LICENSE THIRD-PARTY.md ;;
    esac
  )
  echo "$name $version"
}

pids=
for target in "$@"; do
  build "$target" &
  pids="$pids $!"
done
for pid in $pids; do wait "$pid"; done

cd "$out"
for file in summate-*.tar.gz summate-*.zip; do
  [ -f "$file" ] || continue
  if command -v sha256sum >/dev/null; then sha256sum "$file"; else shasum -a 256 "$file"; fi
done >SHA256SUMS
