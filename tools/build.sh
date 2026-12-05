#!/bin/sh
# Build Pig with cabal, and leave it at src/Pig where test/test.sh looks for it.
#
# The sources are written in she (tools/she). she writes a .hers side file next
# to every module, and a module's .hers inherits the aspect blocks of the
# modules it imports -- so on a clean tree the first pass can look at imports
# whose own .hers is still half written. she therefore has to reach a fixed
# point before the tree can be trusted: build until the .hers files stop
# changing, and report the status of that last round.
#
# Usage: tools/build.sh [cabal build args...]

set -u
cd "$(dirname "$0")/.." || exit 2

hers_sum() {
    find src -name '*.hers' | sort | xargs cat 2>/dev/null | cksum
}

rounds=${EPIGRAM_BUILD_ROUNDS:-5}
i=0
prev=
status=1
while [ "$i" -lt "$rounds" ]; do
    i=$((i + 1))
    if cabal build exe:Pig "$@"; then
        status=0
    else
        status=$?
    fi
    cur=$(hers_sum)
    if [ "$cur" = "$prev" ]; then
        echo "build: .hers files stable after $i round(s) (build status $status)"
        break
    fi
    prev=$cur
done

if [ "$i" -ge "$rounds" ] && [ "$cur" != "$prev" ]; then
    echo "build: .hers files did not settle after $rounds rounds" >&2
    exit 1
fi

if [ "$status" -ne 0 ]; then
    exit "$status"
fi

bin=$(cabal list-bin exe:Pig) || exit 2
cp "$bin" src/Pig || exit 2
echo "build: src/Pig updated from $bin"
