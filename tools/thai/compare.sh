#!/system/bin/sh
# Run with sh in the scratch root after populating old/ and new/ from the two APKs.
set -eu
root=$PWD
test -f books/thai-5000.epub
xp='/body[1]/DocFragment[499]/body[1]/p[9]/text()[1].0'
for round in 1 2 3; do
    versions="old new"
    if [ "$round" = 2 ]; then versions="new old"; fi
    for version in $versions; do
        cd "$root/$version"
        export LD_LIBRARY_PATH=.
        export CACHE="$PWD/$1-$round"
        mkdir "$CACHE"
        for book in ../books/*.epub; do
            printf '%s %s ' "$version" "$round"
            BOOK="$book" ./probe
        done
        export CACHE="$PWD/$1-resume-$round" BOOK=../books/thai-1000.epub XP="$xp" CHECK=1 FINISH=1
        mkdir "$CACHE"
        for trial in resume warm; do
            printf '%s %s %s ' "$version" "$round" "$trial"
            ./probe
        done
        unset BOOK XP CHECK FINISH
    done
done
