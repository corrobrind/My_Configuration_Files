#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "$SCRIPT_DIR/organizedlfolder.sh" ]]; then
  SCRIPT="$SCRIPT_DIR/organizedlfolder.sh"
elif [[ -f "$SCRIPT_DIR/../organizedlfolder.sh" ]]; then
  SCRIPT="$SCRIPT_DIR/../organizedlfolder.sh"
else
  printf 'Test failed: organizedlfolder.sh was not found beside the test or one directory above it.\n' >&2
  exit 1
fi
TEST_DIR="$(mktemp -d)"
ORGANIZED_MONTH="$(date +%Y/%m)"
trap 'rm -rf -- "$TEST_DIR"' EXIT

touch \
  "$TEST_DIR/notes.txt" \
  "$TEST_DIR/report.pdf" \
  "$TEST_DIR/letter.docx" \
  "$TEST_DIR/photo.webp" \
  "$TEST_DIR/diagram.svg" \
  "$TEST_DIR/app.ico" \
  "$TEST_DIR/video.mp4" \
  "$TEST_DIR/song.flac" \
  "$TEST_DIR/backup.tar.gz" \
  "$TEST_DIR/unrelated.sh"

bash "$SCRIPT" "$TEST_DIR"

for file in \
  "$TEST_DIR/Documents/notes.txt" \
  "$TEST_DIR/Documents/PDF/report.pdf" \
  "$TEST_DIR/Documents/Office/letter.docx" \
  "$TEST_DIR/Pictures/Photos/$ORGANIZED_MONTH/photo.webp" \
  "$TEST_DIR/Pictures/Vector/$ORGANIZED_MONTH/diagram.svg" \
  "$TEST_DIR/Pictures/Icons/$ORGANIZED_MONTH/app.ico" \
  "$TEST_DIR/Videos/$ORGANIZED_MONTH/video.mp4" \
  "$TEST_DIR/Music/song.flac" \
  "$TEST_DIR/Archives/backup.tar.gz" \
  "$TEST_DIR/unrelated.sh"; do
  if [[ ! -f "$file" ]]; then
    printf 'Test failed: expected file was not found: %s\n' "$file" >&2
    exit 1
  fi
done

for file in \
  "$TEST_DIR/notes.txt" \
  "$TEST_DIR/report.pdf" \
  "$TEST_DIR/letter.docx" \
  "$TEST_DIR/photo.webp" \
  "$TEST_DIR/diagram.svg" \
  "$TEST_DIR/app.ico" \
  "$TEST_DIR/video.mp4" \
  "$TEST_DIR/song.flac" \
  "$TEST_DIR/backup.tar.gz"; do
  if [[ -e "$file" ]]; then
    printf 'Test failed: source file was not moved: %s\n' "$file" >&2
    exit 1
  fi
done

printf 'organizedlfolder test passed.\n'
