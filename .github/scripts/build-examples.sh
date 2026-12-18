#!/usr/bin/env bash
# Builds every example as its own header says.
#
#     bash .github/scripts/build-examples.sh CLANKER OUT
#
# The opening comment of an example has the command that builds it: a line
# `clanker build ...`, `clanker cpu build ...` or `clanker gpu build ...`.
# This runs each of those lines with the compiler CLANKER, from the
# repository's folder, and puts what they write under OUT. It changes two
# things in a line and no more:
#
#   - a file it writes goes to OUT, under a number, so that no build writes
#     over another's and none writes into the repository;
#   - a file under `~/wifi/` (a network's name and passphrase, a server's
#     certificate: the reader's own) is taken from .github/ci/wifi, where
#     made-up ones are.
#
# A line that names `BOARD.toml` needs a board file of the reader's and is
# counted, not run. The exit code is 0 when every other line built.

set -u

clanker=${1:?the compiler: clanker, or its path}
out=${2:?a folder for what is built}

cd "$(dirname "$0")/../.."
wifi=$PWD/.github/ci/wifi
mkdir -p "$out"

built=0
failed=0
yours=0
files=0

while IFS= read -r file; do
    lines=$(grep -E '^//[[:space:]]+clanker (cpu build|gpu build|fpga build|build) ' "$file")
    [ -n "$lines" ] || continue
    files=$((files + 1))
    while IFS= read -r line; do
        # The command, without the comment's `//`, the word `clanker`, and a
        # note in brackets after it.
        command=$(printf '%s\n' "$line" | sed -E 's|^//[[:space:]]+clanker[[:space:]]+||; s|[[:space:]]{2,}\(.*$||')
        case $command in
            *BOARD*|*\\*) yours=$((yours + 1)); continue ;;
        esac
        read -r -a words <<< "$command"
        number=$(printf '%03d' $((built + failed + 1)))
        made=()
        writes=no
        for i in "${!words[@]}"; do
            word=${words[$i]}
            if [ "$writes" = yes ]; then
                word=$out/$number-$(basename "$word")
                made+=("$word")
            fi
            case $word in
                '~/wifi/'*) word=$wifi/${word#'~/wifi/'} ;;
            esac
            case ${words[$i]} in
                --elf|--uf2|--bin|--obj|--map|-o) writes=yes ;;
                *) writes=no ;;
            esac
            words[$i]=$word
        done

        said=$("$clanker" "${words[@]}" 2>&1 < /dev/null)
        code=$?
        missing=
        for one in "${made[@]}"; do
            [ -s "$one" ] || missing=$one
        done
        if [ $code -ne 0 ] || [ -n "$missing" ]; then
            failed=$((failed + 1))
            echo "FAILED  $file"
            echo "        clanker $command"
            if [ $code -eq 0 ]; then
                echo "        it wrote no $(basename "$missing")"
            else
                printf '%s\n' "$said" | tail -n 6 | sed 's/^/        /'
            fi
        else
            built=$((built + 1))
        fi
    done <<< "$lines"
done < <(find examples -name '*.clank' | LC_ALL=C sort)

echo "$built built, $failed failed, of $files examples; $yours more need a board file of yours"
[ "$failed" -eq 0 ] && [ "$built" -gt 0 ]
