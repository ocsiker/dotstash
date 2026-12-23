#!/bin/bash
# Cach dung: ./lamtrang.sh vao.pdf ra.pdf [muc_trang] [density]
IN="$1"
OUT="$2"
LEVEL="${3:-85}"
DPI="${4:-200}"
if [ -z "$IN" ] || [ -z "$OUT" ]; then
  echo "Cach dung: $0 vao.pdf ra.pdf [85] [200]"
  exit 1
fi
TMP=$(mktemp -d)
magick -density "$DPI" "$IN" "$TMP/p-%04d.png"
magick mogrify -level "0%,${LEVEL}%" "$TMP"/p-*.png
magick "$TMP"/p-*.png "$OUT"
rm -rf "$TMP"
echo "Xong: $OUT"
