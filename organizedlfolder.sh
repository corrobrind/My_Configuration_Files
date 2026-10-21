#!/bin/bash
DIR="${1:-$Home/Downloads}"

mkdir -p "DIR/Documents" "DIR/Pictures"

find "$DIR" -maxdepth 1 -type f -iname '*.pdf' \
  -exec mv -n {} "DIR/Documents" \;

find "$DIR" -maxdepth 1 -type f -iname '*.pdf' \
  \( -iname '*.png' -o -iname '*.jpg' -iname '*.jpeg' \) \
  -exec mv -n {} "$DIR/Pictures/" \;

