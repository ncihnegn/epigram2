#!/bin/sh
# Build Pig with cabal, and leave it at src/Pig where test/test.sh looks for it.
#
# The sources are written in she (tools/she). she writes a .hers side file next
# to every module, and a module's .hers inherits the aspect blocks -- pattern
# synonyms, classes, instances, %format rules -- of the modules it imports. A
# module compiled against a half-written .hers of an import does not compile at
# all (a pattern synonym declared in the import is simply not in scope), so on a
# clean tree the side files must reach a fixed point *before* anything is
# compiled. cabal cannot arrange that: it runs the preprocessor as part of
# compiling a module, in dependency order, so the first module compiled against
# an import whose .hers is still empty fails.
#
# Hence two phases:
#   1. run the preprocessor on its own (ghc -E preprocesses and stops) over
#      every module, repeatedly, until the .hers files stop changing;
#   2. build, which then compiles each module against settled side files.
#
# Usage: tools/build.sh [cabal build args...]

set -u
cd "$(dirname "$0")/.." || exit 2

hers_sum() {
    find src -name '*.hers' | sort | xargs cat 2>/dev/null | cksum
}

# Phase 0: the preprocessor itself, and a `she` on PATH for the modules'
# OPTIONS_GHC pragmas to find (that is how cabal exposes it during a build).
cabal build exe:she || exit $?
she_bin=$(cabal list-bin exe:she) || exit 2
PATH=$(dirname "$she_bin"):$PATH
export PATH

# Phase 1: settle the side files. Each pass preprocesses every module once, in
# a fixed order; one pass is not enough because a module's .hers depends on the
# .hers of its imports, which may themselves only just have been written.
passes=${EPIGRAM_HERS_PASSES:-15}
p=0
cur=$(hers_sum)
while [ "$p" -lt "$passes" ]; do
    p=$((p + 1))
    failed=0
    for f in $(find src -name '*.lhs' | sort); do
        ghc -E "$f" > /dev/null 2>&1 || failed=$((failed + 1))
    done
    prev=$cur
    cur=$(hers_sum)
    echo "build: preprocessor pass $p: $failed module(s) failed, .hers sum $cur"
    if [ "$cur" = "$prev" ]; then
        echo "build: .hers files stable after $p preprocessor pass(es)"
        break
    fi
done
if [ "$cur" != "$prev" ]; then
    echo "build: .hers files did not settle after $passes preprocessor passes" >&2
    exit 1
fi

# Phase 2: build. The side files are settled, so one round should compile
# everything; the loop stays as the check that building did not move them.
rounds=${EPIGRAM_BUILD_ROUNDS:-5}
i=0
status=1
while [ "$i" -lt "$rounds" ]; do
    i=$((i + 1))
    if cabal build exe:Pig "$@"; then
        status=0
    else
        status=$?
    fi
    now=$(hers_sum)
    if [ "$now" = "$cur" ]; then
        echo "build: .hers files unchanged by the build (round $i, build status $status)"
        break
    fi
    cur=$now
done
if [ "$i" -ge "$rounds" ] && [ "$now" != "$cur" ]; then
    echo "build: .hers files did not settle after $rounds build round(s)" >&2
    exit 1
fi

if [ "$status" -ne 0 ]; then
    exit "$status"
fi

bin=$(cabal list-bin exe:Pig) || exit 2
cp "$bin" src/Pig || exit 2
echo "build: src/Pig updated from $bin"
