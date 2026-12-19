#!/bin/bash
# Downloads the Xonotic 0.8.6 game data into the app (1.2 GB). Optional: without it the app is
# small, and you copy the data to the iPhone yourself (see README.md).
set -euo pipefail
cd "$(dirname "$0")/../Sources/Xonotic/GameData"
# SHA-256 of the official release; its contents match the hash pinned by nixpkgs
SHA=50850f8d800e7499722f6ea61e478e96464a375494b5a24da93aa0598cbe964d
zip=$(mktemp -d)/xonotic.zip
trap 'rm -rf "$(dirname "$zip")"' EXIT
for url in https://dl.xonotic.org/xonotic-0.8.6.zip https://dl.unvanquished.net/share/xonotic/release/xonotic-0.8.6.zip; do
  echo "Downloading $url"
  curl -fL --retry 3 -o "$zip" "$url" && break
done
actual=$( (sha256sum "$zip" 2>/dev/null || shasum -a 256 "$zip") | cut -d' ' -f1)
[ "$actual" = "$SHA" ] || { echo "Checksum mismatch, not using the download" >&2; exit 1; }
mkdir -p data
unzip -o -j "$zip" 'Xonotic/data/*.pk3' -d data
ls -lh data
