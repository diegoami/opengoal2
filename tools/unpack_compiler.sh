#!/usr/bin/env bash
# Take TPC.EXE and TURBO.TPL from an archive or floppy image of Turbo Pascal 5.5 into .cache/tp55 (git-ignored).
# usage: tools/unpack_compiler.sh ARCHIVE.7z|DISK.img      needs 7z (package 7zip) and mcopy (package mtools)
set -euo pipefail
[ $# = 1 ] || { sed -n 3p "$0"; exit 2; }
input=$(readlink -f "$1")
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
case "$input" in
  *.img|*.IMG|*.ima) cp "$input" "$tmp/disk.img" ;;
  *) 7z x -y -o"$tmp" "$input" >/dev/null ;;
esac
mkdir -p .cache/tp55 "$tmp/out"
while IFS= read -r -d '' image; do
  for name in TPC.EXE TURBO.TPL; do mcopy -n -o -i "$image" "::$name" "$tmp/out/$name" 2>/dev/null || true; done
done < <(find "$tmp" -iname '*.im[ag]' -print0)
cd "$tmp/out"
sha256sum -c - <<'SUMS' || { echo "not the pinned Turbo Pascal 5.5"; exit 1; }
3155758683fc993653ad7076a0fa2b7d269d8838f4725f424b791f43dc56a909  TPC.EXE
98d24b53817139cb83b7f4ed2723de103772af93a43c9e1e9d8d6d01298b6949  TURBO.TPL
SUMS
cp TPC.EXE TURBO.TPL "$OLDPWD/.cache/tp55/"
