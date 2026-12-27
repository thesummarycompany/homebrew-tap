# Summate for your terminal

One brief from the newsletters, YouTube channels and blogs you follow: [summate.io](https://summate.io)

## Install

**Homebrew**

```
brew install thesummarycompany/tap/summate
```

**macOS and Linux, without Node or Homebrew**

```
curl -fsSL https://raw.githubusercontent.com/thesummarycompany/homebrew-tap/main/install.sh | sh
```

It checks the download against the release's `SHA256SUMS` and puts one program in `~/.local/bin`. It doesn't use sudo or change your shell's settings. [Read it first](install.sh) if you like. On Alpine, run `apk add libstdc++ libgcc` before it. To remove it, delete `~/.local/bin/summate`.

**Windows, with [Scoop](https://scoop.sh)**

```
scoop bucket add summate https://github.com/thesummarycompany/homebrew-tap
scoop install summate
```

**With Node or Bun**

```
npm install -g summate
bunx summate find "AI safety"
```

Then run `summate start`.

## What's in here

The program itself is [summate on npm](https://www.npmjs.com/package/summate). [One workflow](.github/workflows/release.yml) looks there every hour. When there's a new version it checks the package against npm's checksum, builds the standalone programs, tries them on macOS, Linux and Windows, and updates `Formula/` and `bucket/`. Please don't edit those two by hand.

Something wrong? Write to hello@summate.io.

Summate is not open source: see [LICENSE](LICENSE) and [THIRD-PARTY.md](THIRD-PARTY.md).
