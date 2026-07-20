#!/usr/bin/env sh
# Reproduces the failure. Exits non-zero while the bug is present.
#
# Usage: ./check.sh [source]     default: broken.cpp
set -eu

SRC="${1:-broken.cpp}"
CXX="${CXX:-g++}"
OUT="./.check_bin"

FLAGS="-std=c++26 -Og -g3 -fno-omit-frame-pointer -D_GLIBCXX_ASSERTIONS -Wall -Wextra"

echo "building $SRC with $CXX"
# shellcheck disable=SC2086
"$CXX" $FLAGS "$SRC" -o "$OUT"

echo "running"
OUTPUT=$("$OUT")
echo "$OUTPUT"
echo

# The schedule must grow. Pull the delay from each line and compare.
FIRST=$(echo "$OUTPUT" | sed -n 's/.*wait \(-\{0,1\}[0-9]*\) ms/\1/p' | head -1)
SECOND=$(echo "$OUTPUT" | sed -n 's/.*wait \(-\{0,1\}[0-9]*\) ms/\1/p' | sed -n 2p)

rm -f "$OUT"

if [ -z "$FIRST" ] || [ -z "$SECOND" ]; then
    echo "FAIL: could not parse a schedule from the output"
    exit 1
fi

if [ "$FIRST" -le 0 ]; then
    echo "FAIL: first delay is $FIRST ms. A retry schedule cannot start at or below zero."
    echo "      The server gets no recovery time, which matches the reported symptom."
    exit 1
fi

if [ "$SECOND" -le "$FIRST" ]; then
    echo "FAIL: delays do not grow ($FIRST then $SECOND). Backoff is not backing off."
    exit 1
fi

echo "PASS: schedule starts at $FIRST ms and grows to $SECOND ms"
exit 0
