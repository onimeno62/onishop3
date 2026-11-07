#!/usr/bin/env bash
# Builds a "bundled" libsqlite3 from the official SQLite amalgamation — the
# same approach sqlite3_flutter_libs uses on Android — and prints the path
# plus the engine version.
#
# Usage:
#   tool/build_bundled_sqlite.sh [output-dir]
# Environment:
#   ONISHOP_SQLITE_VERSION  e.g. 3500400 (default: latest from sqlite.org)
set -euo pipefail

OUT_DIR="${1:-build/sqlite-bundled}"
mkdir -p "$OUT_DIR"

if [ -f "$OUT_DIR/libsqlite3bundled.so" ]; then
  echo "$OUT_DIR/libsqlite3bundled.so"
  exit 0
fi

if [ -z "${ONISHOP_SQLITE_VERSION:-}" ]; then
  echo "resolving latest SQLite version from sqlite.org ..." >&2
  PAGE=$(curl -fsSL https://sqlite.org/download.html)
  # e.g. sqlite-amalgamation-3500400.zip with its year path on the page
  ONISHOP_SQLITE_VERSION=$(echo "$PAGE" | grep -oE '20[0-9]{2}/sqlite-amalgamation-[0-9]+\.zip' | head -1 | sed -E 's|.*/sqlite-amalgamation-([0-9]+)\.zip|\1|')
  YEAR=$(echo "$PAGE" | grep -oE '20[0-9]{2}/sqlite-amalgamation-[0-9]+\.zip' | head -1 | grep -oE '^20[0-9]{2}')
fi
YEAR="${YEAR:-$(date +%Y)}"
echo "building SQLite $ONISHOP_SQLITE_VERSION ($YEAR)" >&2

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
curl -fsSL "https://sqlite.org/$YEAR/sqlite-amalgamation-$ONISHOP_SQLITE_VERSION.zip" -o "$WORK/sqlite.zip"
unzip -q "$WORK/sqlite.zip" -d "$WORK"
SRC_DIR=$(echo "$WORK"/sqlite-amalgamation-*/)

gcc -O2 -fPIC -shared \
  -DSQLITE_ENABLE_FTS5 \
  -DSQLITE_ENABLE_JSON1 \
  -DSQLITE_ENABLE_MATH_FUNCTIONS \
  -o "$OUT_DIR/libsqlite3bundled.so" \
  "$SRC_DIR/sqlite3.c" "$SRC_DIR/sqlite3ext.h" "$SRC_DIR/sqlite3.h"

echo "$OUT_DIR/libsqlite3bundled.so"
