#!/bin/sh
# Run every vocabulary test suite in this repository, plus the
# Lean algebra check and the generated pitch-word regeneration checks.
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

# Python tool tests (Markdown music preprocessor).  Skipped when
# specific vocabularies were requested, like the checks below
# still run; the integration test needs Factor and LilyPond and
# skips itself when either is missing.
if [ $# -eq 0 ] && command -v python3 >/dev/null 2>&1 &&
   [ -d tools ]; then
    out=$(python3 -m unittest discover -s tools -p 'test_*.py' 2>&1)
    status=$?
    count=$(printf '%s\n' "$out" | sed -n 's/^Ran \([0-9]*\) test.*/\1/p')
    total=$((total + ${count:-0}))
    if [ "$status" -ne 0 ] || [ "${count:-0}" -eq 0 ]; then
        echo "FAIL tools (python, ${count:-0} tests, exit $status)"
        printf '%s\n' "$out" | tail -30
        failed=$((failed + 1))
    else
        echo "ok   tools (python, $count tests)"
    fi
fi

# Generated pitch words must match their generators.
if command -v python3 >/dev/null 2>&1; then
    for generated in pitches microtonal; do
        dir=music/notation/$generated
        [ -f "$dir/generate-$generated.py" ] || continue
        if python3 "$dir/generate-$generated.py" |
           diff -q - "$dir/$generated.factor" >/dev/null; then
            echo "ok   $generated regeneration (no diff)"
        else
            echo "FAIL $generated regeneration (differs from generator)"
            failed=$((failed + 1))
        fi
    done
fi

# The correspondence table must match its generator data.
if command -v python3 >/dev/null 2>&1 && [ -f tools/correspondence.py ]; then
    if python3 tools/correspondence.py |
       diff -q - CORRESPONDENCE.md >/dev/null; then
        echo "ok   correspondence regeneration (no diff)"
    else
        echo "FAIL correspondence regeneration (differs from generator)"
        failed=$((failed + 1))
    fi
fi

# The composition-editor Space's shared music data must match
# the Factor vocabularies it is generated from.
if command -v python3 >/dev/null 2>&1 && [ -f tools/sync-space-data.py ]; then
    if python3 tools/sync-space-data.py --check; then
        :
    else
        failed=$((failed + 1))
    fi
fi

# Lean proofs: each file must check with no sorryAx and at least
# one audited theorem (zero "depends on axioms" lines means the
# axiom audit silently did not run).  TuningTable imports
# NotationAlgebra, so the latter is compiled to a temporary
# .olean first and put on LEAN_PATH for the former.
LEAN_BIN=${LEAN_BIN:-}
if [ -z "$LEAN_BIN" ]; then
    if command -v lean >/dev/null 2>&1; then
        LEAN_BIN=lean
    elif [ -x "$HOME/.elan/bin/lean" ]; then
        LEAN_BIN=$HOME/.elan/bin/lean
    fi
fi
if [ -n "$LEAN_BIN" ]; then
    lean_tmp=$(mktemp -d)
    for lean_file in lean/NotationAlgebra.lean lean/TuningTable.lean; do
        [ -f "$lean_file" ] || continue
        if [ "$lean_file" = lean/NotationAlgebra.lean ]; then
            out=$("$LEAN_BIN" -o "$lean_tmp/NotationAlgebra.olean" \
                "$lean_file" 2>&1)
            status=$?
        elif [ -f "$lean_tmp/NotationAlgebra.olean" ]; then
            out=$(LEAN_PATH="$lean_tmp${LEAN_PATH:+:$LEAN_PATH}" \
                "$LEAN_BIN" "$lean_file" 2>&1)
            status=$?
        else
            out="NotationAlgebra.olean missing (previous Lean check failed)"
            status=1
        fi
        axioms=$(printf '%s\n' "$out" | grep -c 'depends on axioms')
        if [ "$status" -ne 0 ] || [ "$axioms" -eq 0 ] ||
           printf '%s\n' "$out" | grep -q 'sorryAx'; then
            echo "FAIL $lean_file (exit $status, $axioms theorems)"
            printf '%s\n' "$out" | tail -30
            failed=$((failed + 1))
        else
            echo "ok   $lean_file ($axioms theorems, no sorryAx)"
        fi
    done
    rm -rf "$lean_tmp"
else
    echo "skip lean/NotationAlgebra.lean lean/TuningTable.lean (no Lean executable)"
fi

echo "----"
echo "$total unit tests, $failed failing suite(s)"
[ "$failed" -eq 0 ]
