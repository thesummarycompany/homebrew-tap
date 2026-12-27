#!/bin/sh
# Installs summate, a program for your terminal: https://summate.io
#
#   curl -fsSL https://raw.githubusercontent.com/thesummarycompany/homebrew-tap/main/install.sh | sh
#
# It downloads one program, checks it against the published checksum and puts it in
# ~/.local/bin. It never asks for your password and changes no settings of yours.
#
#   SUMMATE_VERSION=0.1.0      a particular version, not the newest
#   SUMMATE_INSTALL_DIR=/path  somewhere else than ~/.local/bin
#
# To remove it: rm ~/.local/bin/summate

set -eu

say() { printf '%s\n' "$*"; }
fail() {
  printf 'summate: %s\n' "$*" >&2
  exit 1
}
has() { command -v "$1" >/dev/null 2>&1; }

download() { # address, file
  # Never plain http, except from this computer (that is how it's tested).
  case $1 in
    https://*) only='=https' ;;
    http://127.0.0.1:*) only='=http' ;;
    *) fail "Refusing to download from $1" ;;
  esac
  if has curl; then
    curl -fsSL --proto "$only" --retry 2 -o "$2" "$1"
  elif has wget; then
    wget -q -O "$2" "$1"
  else
    fail "This needs curl or wget."
  fi
}

checksum() {
  if has sha256sum; then
    sha256sum "$1"
  elif has shasum; then
    shasum -a 256 "$1"
  elif has openssl; then
    openssl dgst -sha256 -r "$1"
  else
    fail "This needs sha256sum, shasum or openssl to check the download."
  fi | cut -d ' ' -f 1
}

find_system() {
  other="With Node 20 or later you can still run: npm install -g summate"
  arch=$(uname -m)
  case $(uname -s) in
    Darwin)
      system=darwin
      # An Intel terminal on an Apple processor.
      if [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || :)" = 1 ]; then arch=arm64; fi
      ;;
    Linux) system=linux ;;
    MINGW* | MSYS* | CYGWIN*)
      fail "On Windows, use Scoop or npm: https://github.com/thesummarycompany/homebrew-tap" ;;
    *) fail "There's no program for $(uname -s) yet. $other" ;;
  esac
  case $arch in
    arm64 | aarch64) arch=arm64 ;;
    x86_64 | amd64) arch=x64 ;;
    *) fail "There's no program for $arch processors yet. $other" ;;
  esac
  libc=
  if [ "$system" = linux ]; then
    for file in /lib/ld-musl-*; do
      if [ -e "$file" ]; then libc=-musl; fi
    done
    # Some glibc systems have musl installed beside it.
    if has getconf && getconf GNU_LIBC_VERSION >/dev/null 2>&1; then libc=; fi
    if [ -n "$libc" ] && [ -f /etc/alpine-release ] && [ ! -e /usr/lib/libstdc++.so.6 ]; then
      fail "Alpine needs two packages for this first. Run: apk add libstdc++ libgcc"
    fi
  fi
}

# Everything happens in here, and it's called on the last line, so that a download that
# breaks off halfway runs nothing.
main() {
  find_system
  name=summate-$system-$arch$libc
  file=$name.tar.gz

  releases=${SUMMATE_RELEASES:-https://github.com/thesummarycompany/homebrew-tap/releases}
  if [ -n "${SUMMATE_VERSION:-}" ]; then
    from=$releases/download/v${SUMMATE_VERSION#v}
  else
    from=$releases/latest/download
  fi
  if [ -n "${SUMMATE_INSTALL_DIR:-}" ]; then
    folder=$SUMMATE_INSTALL_DIR
  else
    folder=${HOME:?}/.local/bin
  fi

  has tar || fail "This needs tar."
  work=$(mktemp -d)
  next=
  trap 'rm -rf "$work"; [ -z "$next" ] || rm -f "$next"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  say "Downloading $name..."
  download "$from/SHA256SUMS" "$work/SHA256SUMS" || fail "Couldn't download $from/SHA256SUMS"
  download "$from/$file" "$work/$file" || fail "Couldn't download $from/$file"

  expected=$(awk -v file="$file" '$2 == file { print $1 }' "$work/SHA256SUMS")
  [ ${#expected} -eq 64 ] || fail "There's no checksum for $file. Nothing was installed."
  actual=$(checksum "$work/$file")
  [ "$actual" = "$expected" ] ||
    fail "The download doesn't match its checksum. Nothing was installed. Try again, and if it keeps happening write to hello@summate.io."

  tar -xzf "$work/$file" -C "$work" summate
  chmod 755 "$work/summate"
  mkdir -p "$folder"
  # Copied beside the old one and moved over it, so there's never half a program.
  next=$folder/.summate.$$
  cp "$work/summate" "$next"
  if ! version=$("$next" --version 2>"$work/error"); then
    head -n 3 "$work/error" >&2
    fail "It doesn't run on this computer. Nothing was installed. $other"
  fi
  mv -f "$next" "$folder/summate"
  next=

  say "Installed summate $version in $folder"
  found=$(command -v summate || :)
  case ":$PATH:" in
    *":$folder:"*)
      if [ "$found" != "$folder/summate" ]; then
        say "Another summate comes first on your PATH: $found"
      fi
      say "Try: summate find \"AI safety\""
      ;;
    *)
      say ""
      say "Your terminal doesn't look in that folder yet. Add this line to your shell's"
      say "settings (such as ~/.zshrc or ~/.bashrc), then open a new terminal:"
      say ""
      say "  export PATH=\"$folder:\$PATH\""
      ;;
  esac
}

main "$@"
