#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WEBUI_FILE="$ROOT_DIR/webroot/index.html"
REGDB_URL="https://git.kernel.org/pub/scm/linux/kernel/git/wens/wireless-regdb.git/plain/db.txt"
TEST_DIR="$(mktemp -d)"

cleanup() {
    rm -rf "$TEST_DIR"
}
trap cleanup EXIT

curl --fail --location --silent --show-error "$REGDB_URL" \
    --output "$TEST_DIR/db.txt"

grep -oE 'code: "[A-Z]{2}"' "$WEBUI_FILE" \
    | sed -E 's/.*"([A-Z]{2})".*/\1/' \
    | sort -u > "$TEST_DIR/webui-codes.txt"

grep -oE '^country [A-Z]{2}:' "$TEST_DIR/db.txt" \
    | sed -E 's/^country ([A-Z]{2}):/\1/' \
    | sort -u > "$TEST_DIR/regdb-codes.txt"

if ! diff -u "$TEST_DIR/regdb-codes.txt" "$TEST_DIR/webui-codes.txt"; then
    echo "WebUI country codes do not match the maintained wireless-regdb." >&2
    exit 1
fi

code_count="$(wc -l < "$TEST_DIR/webui-codes.txt" | tr -d ' ')"
echo "WebUI matches all $code_count wireless-regdb country codes."
