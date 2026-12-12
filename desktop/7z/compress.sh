#!/usr/bin/env bash
set -euo pipefail
shopt -s lastpipe

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="$(dirname "${HERE}")/_lib"

if [[ "$#" == 0 ]]; then
  exit 0
fi

FILES=()
for ARG in "$@"; do
  FILES+=("$(readlink -m "${ARG}")")
done

OUTFILE=""
if [[ "$#" == 1 ]]; then
  # Single file or folder: archive name = its own name
  TARGET="${FILES[0]}"
  BASE="$(basename "${TARGET}")"
  BASE="${BASE%/}"
  DIR="$(dirname "${TARGET}")"
  OUTFILE="${DIR}/${BASE}.7z"
else
  # Multiple items: archive in the parent folder of the first selected item
  FIRST="${FILES[0]}"
  PARENT_DIR="$(dirname "${FIRST}")"
  BASE="$(basename "${PARENT_DIR}")"
  BASE="${BASE%/}"
  OUTFILE="${PARENT_DIR}/${BASE}.7z"
fi

if [[ -e "${OUTFILE}" ]]; then
  "${LIB}/confirm.sh" --title "File compressor" "Archive exists:\n${OUTFILE}\n\nOverwrite?" || exit 1
  "${LIB}/move_to_trash.sh" "${OUTFILE}"
fi

read -r PROGRESS_SERVICE PROGRESS_OBJECT <<< "$("${LIB}/progress_bar/init.sh" "Creating archive:\n${OUTFILE}" --hide-cancel --disable-autoclose)"

set +e
# 7z settings:
# -t7z : 7z format
# -mx=9 : highest compression level
stdbuf -o0 -e0 7z a -t7z -mx=9 -bsp1 -- "${OUTFILE}" "${FILES[@]}" 2>&1 | tr '\b\r' '\n\n' | \
while IFS= read -r line; do
  if [[ "${line}" =~ ([0-9]{1,3})% ]]; then
    PERCENTAGE="${BASH_REMATCH[1]}"
    (( PERCENTAGE > 100 )) && PERCENTAGE=100

    "${LIB}/progress_bar/update.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}" --value "${PERCENTAGE}"
  fi
done

ZIP_STATUS="${PIPESTATUS[0]:-1}" # This needs to be directly after the loop being piped to
set -e

if [[ "${ZIP_STATUS}" != 0 ]]; then
  "${LIB}/progress_bar/close.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}"
  "${LIB}/move_to_trash.sh" "${OUTFILE}"
  "${LIB}/error.sh" "Archive creation failed:\n${OUTFILE}"
  exit "${ZIP_STATUS}"
fi

"${LIB}/progress_bar/update.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}" --value 100

# Make sure everything is written before Dolphin/Ark sees it
sync
sleep 1

"${LIB}/progress_bar/close.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}"
"${LIB}/popup.sh" --title "Archive created" "${OUTFILE}" --ttl 3
