#!/bin/sh
# Run every vocabulary test suite in this repository, plus the
# Lean algebra check and the pitch-word regeneration check.
#
# Why this script exists: Factor's tools.test only runs tests for
# vocabularies that are already loaded. Running `"music" test`
# without loading music first silently runs nothing, and the empty
# output looks like success (learned 2026-12-13, when several
# suites turned out never to have run). This script loads each
# vocabulary before testing it, counts the "Unit Test:" blocks,
# and fails if a suite runs zero tests or reports a failure.
# Each vocabulary gets its own Factor process: running all suites
# in one process lets vocabularies interfere (factor.lean fails
# that way while passing alone).
#
# Usage: ./run-tests.sh [vocab ...]
#   With no arguments, every *-tests.factor in the tree is run.
#   FACTOR_BIN overrides the Factor executable; LEAN_BIN the Lean
#   executable (Lean check is skipped if none is found).

set -u
cd "$(dirname "$0")" || exit 1
ROOT=$PWD

FACTOR_BIN=${FACTOR_BIN:-}
if [ -z "$FACTOR_BIN" ]; then
    # NB: a bare `factor` on PATH is usually GNU coreutils' factor,
    # not the language; prefer the known install location.
    if [ -x "$HOME/workspace/tools/factor/factor" ]; then
        FACTOR_BIN=$HOME/workspace/tools/factor/factor
    elif command -v factor >/dev/null 2>&1; then
        FACTOR_BIN=factor
    else
        echo "run-tests: no Factor executable found (set FACTOR_BIN)" >&2
        exit 1
    fi
fi

# Vocabulary name from a test file path: the directory, dotted.
# music/music-tests.factor -> music
# music/notation/notation-tests.factor -> music.notation
vocab_of() {
    dirname "$1" | tr / .
}

if [ $# -gt 0 ]; then
    VOCABS="$*"
else
    VOCABS=$(find . -name '*-tests.factor' | sort |
             while read -r f; do vocab_of "${f#./}"; done)
fi

total=0
failed=0
for vocab in $VOCABS; do
    out=$(timeout 300 "$FACTOR_BIN" -roots="$ROOT" \
        -e="USING: tools.test $vocab ; \"$vocab\" test" 2>&1)
    status=$?
    count=$(printf '%s\n' "$out" | grep -c 'Unit Test:')
    total=$((total + count))
    if [ "$status" -ne 0 ] || [ "$count" -eq 0 ] ||
       printf '%s\n' "$out" | grep -q 'test failed\|=== Expected'; then
        echo "FAIL $vocab ($count tests, exit $status)"
        printf '%s\n' "$out" | tail -30
        failed=$((failed + 1))
    else
        echo "ok   $vocab ($count tests)"
    fi
done

# Generated pitch words must match their generator.
if command -v python3 >/dev/null 2>&1 &&
   [ -f music/notation/pitches/generate-pitches.py ]; then
    if python3 music/notation/pitches/generate-pitches.py |
       diff -q - music/notation/pitches/pitches.factor >/dev/null; then
        echo "ok   pitches regeneration (no diff)"
    else
        echo "FAIL pitches regeneration (differs from generator)"
        failed=$((failed + 1))
    fi
fi

# Lean interval algebra: must check with no sorryAx.
LEAN_BIN=${LEAN_BIN:-}
if [ -z "$LEAN_BIN" ]; then
    if command -v lean >/dev/null 2>&1; then
        LEAN_BIN=lean
    elif [ -x "$HOME/.elan/bin/lean" ]; then
        LEAN_BIN=$HOME/.elan/bin/lean
    fi
fi
if [ -n "$LEAN_BIN" ] && [ -f lean/NotationAlgebra.lean ]; then
    out=$("$LEAN_BIN" lean/NotationAlgebra.lean 2>&1)
    status=$?
    axioms=$(printf '%s\n' "$out" | grep -c 'depends on axioms')
    if [ "$status" -ne 0 ] ||
       printf '%s\n' "$out" | grep -q 'sorryAx'; then
        echo "FAIL lean/NotationAlgebra.lean (exit $status)"
        printf '%s\n' "$out" | tail -30
        failed=$((failed + 1))
    else
        echo "ok   lean/NotationAlgebra.lean ($axioms theorems, no sorryAx)"
    fi
else
    echo "skip lean/NotationAlgebra.lean (no Lean executable)"
fi

echo "----"
echo "$total unit tests, $failed failing suite(s)"
[ "$failed" -eq 0 ]
