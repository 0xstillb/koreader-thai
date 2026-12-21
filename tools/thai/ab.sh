#!/system/bin/sh
# Fresh directory, generated fixtures only. Run the real plugin separately.
set -eu
export LD_LIBRARY_PATH=. LAZY=1
work="$PWD/$1"
mkdir "$work"
for kind in dense broken thai; do
    mkdir "$work/$kind"
    AB_TEST=1 PREFETCH=2 CACHE="$work/$kind" BOOK="books/$kind-500.epub" ./probe
done
mkdir "$work/close"
export CACHE="$work/close" BOOK=books/thai-5000.epub
WORKER=1 EARLY_CLOSE=1 EXPECT_IMPORT=deferred ./probe
EXPECT_IMPORT=deferred ./probe
mkdir "$work/small"
BOOK=books/thai-50.epub FORCE_LAZY=1 CACHE="$work/small" REPORT_SPINE=1 ./probe
for kind in rich styles; do
    export BOOK="books/$kind-500.epub" CACHE="$work/$kind"
    mkdir "$CACHE"
    REPORT_SPINE=1 CHECK=1 RESIZE=1 ./probe
done
echo "OK EPUB navigation, search, fallback, early close and styles"
