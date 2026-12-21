#!/usr/bin/env bash
set -euo pipefail

# Print accepted options when arguments are invalid.
usage() {
  printf 'Usage: %s [--dry-run] [DIRECTORY]\n' "${0##*/}" >&2
}

# Parse dry-run mode and an optional target directory.
DRY_RUN=false
DIR=
while (($#)); do
  case "$1" in
    --dry-run)
      DRY_RUN=true
      ;;
    --)
      shift
      if (($# > 1)) || [[ -n "$DIR" ]]; then
        usage
        exit 2
      fi
      if (($# == 1)); then
        DIR="$1"
      fi
      break
      ;;
    -*)
      usage
      exit 2
      ;;
    *)
      if [[ -n "$DIR" ]]; then
        usage
        exit 2
      fi
      DIR="$1"
      ;;
  esac
  shift
done

# Default to Downloads and reject existing non-directory targets.
DIR="${DIR:-$HOME/Downloads}"

if [[ (-e "$DIR" || -L "$DIR") && ! -d "$DIR" ]]; then
  printf 'Error: target path is not a directory: %s\n' "$DIR" >&2
  exit 1
fi

# Build destination paths, reporting them without creating anything in dry-run mode.
DATE_PATH="$(date +%Y/%m)"
destinations=(
  "Documents"
  "Documents/PDF"
  "Documents/Office"
  "Pictures/Photos/$DATE_PATH"
  "Pictures/Vector/$DATE_PATH"
  "Pictures/Icons/$DATE_PATH"
  "Videos/$DATE_PATH"
  "Music"
  "Archives"
)
if [[ "$DRY_RUN" == true ]]; then
  for destination in "${destinations[@]}"; do
    if [[ ! -d "$DIR/$destination" ]]; then
      printf 'Would create directory: %s\n' "$DIR/$destination"
    fi
  done
else
  for destination in "${destinations[@]}"; do
    mkdir -p -- "$DIR/$destination"
  done
fi

# Collect top-level documents using case-insensitive extension matching.
shopt -s nullglob nocaseglob
documents=()
for file in "$DIR"/*.txt "$DIR"/*.md; do
  [[ -f "$file" ]] && documents+=("$file")
done

pdf_documents=()
for file in "$DIR"/*.pdf; do
  [[ -f "$file" ]] && pdf_documents+=("$file")
done

office_documents=()
for file in "$DIR"/*.doc "$DIR"/*.docx "$DIR"/*.odt "$DIR"/*.rtf; do
  [[ -f "$file" ]] && office_documents+=("$file")
done

# Group raster images, SVGs, and icons into separate destination categories.
photos=()
for file in "$DIR"/*.png "$DIR"/*.jpg "$DIR"/*.jpeg "$DIR"/*.gif "$DIR"/*.bmp "$DIR"/*.tif "$DIR"/*.tiff "$DIR"/*.webp "$DIR"/*.heic "$DIR"/*.heif "$DIR"/*.avif "$DIR"/*.jfif; do
  [[ -f "$file" ]] && photos+=("$file")
done

vectors=()
for file in "$DIR"/*.svg; do
  [[ -f "$file" ]] && vectors+=("$file")
done

icons=()
for file in "$DIR"/*.ico; do
  [[ -f "$file" ]] && icons+=("$file")
done

# Collect video, audio, and archive files for their respective destinations.
videos=()
for file in "$DIR"/*.mp4 "$DIR"/*.mkv "$DIR"/*.mov "$DIR"/*.avi "$DIR"/*.wmv "$DIR"/*.flv "$DIR"/*.webm "$DIR"/*.m4v "$DIR"/*.mpg "$DIR"/*.mpeg "$DIR"/*.3gp "$DIR"/*.ts "$DIR"/*.ogv; do
  [[ -f "$file" ]] && videos+=("$file")
done

audio=()
for file in "$DIR"/*.mp3 "$DIR"/*.wav "$DIR"/*.flac "$DIR"/*.aac "$DIR"/*.ogg "$DIR"/*.opus "$DIR"/*.m4a "$DIR"/*.wma "$DIR"/*.aiff "$DIR"/*.alac "$DIR"/*.mid "$DIR"/*.midi; do
  [[ -f "$file" ]] && audio+=("$file")
done

archives=()
for file in "$DIR"/*.zip "$DIR"/*.7z "$DIR"/*.rar "$DIR"/*.tar "$DIR"/*.gz "$DIR"/*.bz2 "$DIR"/*.xz "$DIR"/*.zst "$DIR"/*.tgz "$DIR"/*.tbz2 "$DIR"/*.txz; do
  [[ -f "$file" ]] && archives+=("$file")
done

# Move a category without overwriting conflicts, or report intended moves in dry-run mode.
move_files() {
  local category="$1"
  shift
  local source destination

  for source in "$@"; do
    destination="$DIR/$category/${source##*/}"
    if [[ -e "$destination" || -L "$destination" ]]; then
      printf 'Conflict: destination already exists; skipping %s (destination: %s)\n' "$source" "$destination" >&2
    elif [[ "$DRY_RUN" == true ]]; then
      printf 'Would move: %s -> %s\n' "$source" "$destination"
    else
      mv -n -- "$source" "$DIR/$category/"
      if [[ -e "$source" || -L "$source" ]]; then
        printf 'Conflict: destination already exists; skipping %s (destination: %s)\n' "$source" "$destination" >&2
      fi
    fi
  done
}

# Apply the shared mover to each collected file category.
move_files "Documents" "${documents[@]}"
move_files "Documents/PDF" "${pdf_documents[@]}"
move_files "Documents/Office" "${office_documents[@]}"
move_files "Pictures/Photos/$DATE_PATH" "${photos[@]}"
move_files "Pictures/Vector/$DATE_PATH" "${vectors[@]}"
move_files "Pictures/Icons/$DATE_PATH" "${icons[@]}"
move_files "Videos/$DATE_PATH" "${videos[@]}"
move_files "Music" "${audio[@]}"
move_files "Archives" "${archives[@]}"
