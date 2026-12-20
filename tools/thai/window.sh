#!/system/bin/sh
# Run from an isolated probe directory with freshly generated books.
set -eu
export LD_LIBRARY_PATH=. BOOK=books/single-600.epub
mid='/body[1]/DocFragment[1]/body[1]/p[1801]/text()[1].0'
end='/body[1]/DocFragment[1]/body[1]/p[6901]/text()[1].0'
for scenario in first middle worker tracked; do
    export CACHE="$PWD/$1-$scenario"
    mkdir "$CACHE"
    case "$scenario" in
        first) CHECK=1 JUMP="$end" ./probe ;;
        middle) CHECK=1 XP="$mid" JUMP="$end" FINISH=1 ./probe ;;
        worker)
            XP="$mid" WORKER=1 ./probe
            XP="$mid" CHECK=1 ./probe ;;
        tracked) XP="$mid" GRIMMLINK=1 ./probe ;;
    esac
done
