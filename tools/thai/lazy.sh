#!/system/bin/sh
# Use the generated Thai 5000 fixture in a new isolated directory.
set -eu
export LD_LIBRARY_PATH=. BOOK=books/thai-5000.epub LAZY=1
sh jump.sh "$1"
work="$PWD/$1"
xp="$(sed -n 's/^300 //p' "$work/anchors")"
pages="$(cat "$work/anchors.pages")"
test -n "$xp"
test -n "$pages"
# Closing before the worker finishes must leave no usable partial cache.
CACHE="$work/absent-page" XP="$xp" EXPECT_IMPORT=deferred ./probe
# The worker must materialize all chapters, then save an exact cache.
export CACHE="$work/worker"
mkdir "$CACHE"
XP="$xp" EXPECT_IMPORT=deferred WORKER=1 ./probe
XP="$xp" EXPECT_IMPORT=warm EXPECTED_PAGES="$pages" CHECK=1 ./probe
# With the initial layout disabled, no placeholders may survive.
export CACHE="$work/full"
mkdir "$CACHE"
FULL=1 EXPECT_IMPORT=5000 EXPECTED_PAGES="$pages" ./probe
# Small and single-spine books retain their existing import behavior.
for sample in thai-50 single-300; do
    export CACHE="$work/$sample"
    mkdir "$CACHE"
    count=50
    if [ "$sample" = single-300 ]; then count=1; fi
    BOOK="books/$sample.epub" EXPECT_IMPORT="$count" CHECK=1 ./probe
done
mkdir "$work/anchor"
CACHE="$work/anchor" BOOK=books/anchor-500.epub CHECK=1 CHECK_ANCHOR=1 ./probe
echo "OK lazy import, fallback and worker cache"
