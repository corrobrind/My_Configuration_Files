#!/bin/bash
DIR="${1:-$HOME/Downloads}"

mkdir -p "$DIR/Documents" "$DIR/Pictures"

shopt -s nullglob nocaseglob
for file in "$DIR"/*.pdf; do
  [[ -f "$file" ]] && mv -n -- "$file" "$DIR/Documents/"
done

for file in "$DIR"/*.png "$DIR"/*.jpg "$DIR"/*.jpeg; do
  [[ -f "$file" ]] && mv -n -- "$file" "$DIR/Pictures/"
done
