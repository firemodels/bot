#!/bin/bash

if [ "$#" -ne 1 ] || [ -z "$1" ]; then
  printf 'Usage: %s INPUT.html\n' "${0##*/}" >&2
  exit 2
fi

case $1 in
  *.[Hh][Tt][Mm][Ll]) output="${1%.*}.md" ;;
  *)
    printf 'Expected an .html input file: %s\n' "$1" >&2
    exit 2
    ;;
esac

if ! command -v pandoc >/dev/null 2>&1; then
  printf 'Pandoc is required. Install it from https://pandoc.org/installing.html.\n' >&2
  exit 1
fi

if [ ! -f "$1" ]; then
  printf 'Input file not found: %s\n' "$1" >&2
  exit 1
fi

if [ "$1" -ef "$output" ]; then
  printf 'Input and output refer to the same file.\n' >&2
  exit 1
fi

exec pandoc --from=html --to=gfm --wrap=none --eol=native --output="$output" < "$1"
