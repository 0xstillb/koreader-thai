#!/system/bin/sh
# Use an empty scratch directory per run and an EPUB with >300 pages.
set -eu
export LD_LIBRARY_PATH=. BOOK="${BOOK:-books/thai-5000.epub}"
work="$PWD/$1"
mkdir "$work"
export ANCHORS="$work/anchors"
run() {
    export CACHE="$work/$1-${JUMP_SCROLL:-page}"
    mkdir "$CACHE"
    JUMP_CASE="$1" ./probe
}
unset XP JUMP_SCROLL
run reference
for mode in page scroll; do
    if [ "$mode" = scroll ]; then export JUMP_SCROLL=1; fi
    for case in absent disabled untracked handoff tracked; do
        run "$case"
    done
    XP="$(sed -n 's/^300 //p' "$ANCHORS")"
    export XP
    run resume
    unset XP
done
