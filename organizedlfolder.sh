#!/usr/bin/env bash
set -euo pipefail

DIR="${1:-$HOME/Downloads}"

if [[ (-e "$DIR" || -L "$DIR") && ! -d "$DIR" ]]; then
  printf 'Error: target path is not a directory: %s\n' "$DIR" >&2
  exit 1
fi

mkdir -p -- "$DIR/Documents" "$DIR/Pictures"

shopt -s nullglob nocaseglob
pdfs=()
for file in "$DIR"/*.pdf; do
  [[ -f "$file" ]] && pdfs+=("$file")
done

images=()
for file in "$DIR"/*.png "$DIR"/*.jpg "$DIR"/*.jpeg; do
  [[ -f "$file" ]] && images+=("$file")
done

if ((${#pdfs[@]})); then
  mv -n -- "${pdfs[@]}" "$DIR/Documents/"
fi

if ((${#images[@]})); then
  mv -n -- "${images[@]}" "$DIR/Pictures/"
fi
