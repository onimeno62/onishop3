#!/usr/bin/env bash
# Builds SQLCipher from source for the compatibility spike (Package 3).
#
# SQLCipher 4.20.0 bundles SQLite core 3.54.1, so the onishop STRICT-table
# schema is in range. The amalgamation is generated with the vendored
# jimsh0 interpreter (no system tclsh needed) and compiled against OpenSSL.
#
# Usage: tool/build_sqlcipher_spike.sh [output-dir]
# Prints the path of the built libsqlcipher.so.
set -euo pipefail

OUT_DIR="${1:-build/sqlcipher-spike}"
mkdir -p "$OUT_DIR"
OUT_DIR=$(cd "$OUT_DIR" && pwd)

if [ -f "$OUT_DIR/libsqlcipher.so" ]; then
  echo "$OUT_DIR/libsqlcipher.so"
  exit 0
fi

SRC="/tmp/sqlcipher-4.20.0"
if [ ! -d "$SRC" ]; then
  echo "downloading sqlcipher v4.20.0 ..." >&2
  curl -fsSL -o /tmp/sqlcipher.tar.gz \
    "https://codeload.github.com/sqlcipher/sqlcipher/tar.gz/refs/tags/v4.20.0"
  rm -rf "$SRC"
  tar xzf /tmp/sqlcipher.tar.gz -C /tmp
fi

cd "$SRC"
if [ ! -f sqlite3.c ]; then
  ./configure CFLAGS="-DSQLITE_HAS_CODEC -DSQLITE_TEMP_STORE=2" \
    LDFLAGS="-lcrypto" > /dev/null 2>&1
  make sqlite3.c > /dev/null 2>&1
fi

gcc -O2 -fPIC -shared \
  -DSQLITE_HAS_CODEC -DSQLITE_TEMP_STORE=2 \
  -DSQLITE_EXTRA_INIT=sqlcipher_extra_init \
  -DSQLITE_EXTRA_SHUTDOWN=sqlcipher_extra_shutdown \
  sqlite3.c -o "$OUT_DIR/libsqlcipher.so" -lcrypto -lpthread -ldl -lm

echo "$OUT_DIR/libsqlcipher.so"
