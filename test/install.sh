#!/bin/sh
# Installs a program with install.sh from files on this computer, and tries it.
#
#   test/install.sh out linux-x64
#
# It also checks that a changed download and an unknown processor are refused.
# Needs node, for the pretend download server and the smoke test.
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
files=$(cd "$1" && pwd)
target=$2
work=$(mktemp -d)
server=
trap '[ -z "$server" ] || kill "$server"; rm -rf "$work"' EXIT
export HOME="$work/home"
program=$HOME/.local/bin/summate

mkdir -p "$HOME" "$work/good/latest" "$work/bad/latest/download" "$work/bin"
ln -s "$files" "$work/good/latest/download"
cp "$files/SHA256SUMS" "$work/bad/latest/download/"
echo changed >"$work/bad/latest/download/summate-$target.tar.gz"

node -e '
  const http = require("http"), fs = require("fs");
  const server = http.createServer((q, r) => {
    try { r.end(fs.readFileSync(process.argv[1] + q.url)); }
    catch { r.writeHead(404).end(); }
  });
  server.listen(0, "127.0.0.1", () =>
    fs.writeFileSync(process.argv[1] + "/port", String(server.address().port)));
' "$work" &
server=$!
tries=0
until [ -s "$work/port" ]; do
  tries=$((tries + 1))
  [ "$tries" -lt 50 ] || { echo "The test server didn't start" >&2; exit 1; }
  sleep 0.2
done
at=http://127.0.0.1:$(cat "$work/port")

refused() { # what it should say, then the command
  words=$1
  shift
  if "$@" >"$work/said" 2>&1; then echo "It should have refused" >&2; exit 1; fi
  grep -q "$words" "$work/said" || { cat "$work/said" >&2; exit 1; }
  [ ! -e "$program" ] || { echo "It installed something" >&2; exit 1; }
  echo "ok  refused: $words"
}
refused "doesn't match its checksum" env SUMMATE_RELEASES="$at/bad" sh "$root/install.sh"
# shellcheck disable=SC2016 # $1 is for the script being written.
printf '#!/bin/sh\n[ "$1" = -m ] && echo riscv64 || echo Linux\n' >"$work/bin/uname"
chmod +x "$work/bin/uname"
refused "no program for riscv64" env PATH="$work/bin:$PATH" SUMMATE_RELEASES="$at/good" \
  sh "$root/install.sh"

# Cut off before its last line, it has to do nothing.
sed '$d' "$root/install.sh" | SUMMATE_RELEASES="$at/good" sh
[ ! -e "$program" ] || { echo "Half a script installed something" >&2; exit 1; }
echo "ok  a cut-off script does nothing"

SUMMATE_RELEASES="$at/good" sh "$root/install.sh"
node "$root/test/smoke.mjs" "$program"

# Settings in the folder someone happens to be in must not change the program.
mkdir "$work/folder"
cd "$work/folder"
echo 'SUMMATE_URL=ftp://wrong' >.env
echo 'preload = ["./wrong.js"]' >bunfig.toml
echo 'console.log("wrong")' >wrong.js
said=$("$program" list 2>&1 || :)
[ "$said" = "You need to sign in first. Run: summate login" ] || { echo "$said" >&2; exit 1; }
echo "ok  ignores .env and bunfig.toml"
