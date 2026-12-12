#!/usr/bin/env bash
set -euo pipefail

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="$(dirname "${HERE}")/_lib"

if (("$#" < 2)); then
  echo >&2 "Requires at least 2 images"
  exit 1
fi

FILES=()
for ARG in "$@"; do
  FILES+=("$(readlink -m "${ARG}")")
done

DIR="$(dirname "${FILES[0]}")"
FOLDER_NAME="$(basename "${DIR}")"
OUTPUT_FILE="${DIR}/${FOLDER_NAME}.png"

magick "${FILES[@]}" -background black -gravity center -bordercolor black -border 0x4 -append -layers flatten "${OUTPUT_FILE}"

"${LIB}/popup.sh" --title "Image combiner" "Combined $# images into '${OUTPUT_FILE}'"
