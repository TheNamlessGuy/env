#!/usr/bin/env bash
set -euo pipefail

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="$(dirname "${HERE}")/_lib"

if [[ "$#" == 0 ]]; then
  exit 0
fi

TOTAL="$#"
CURRENT=0

read -r PROGRESS_SERVICE PROGRESS_OBJECT <<< "$("${LIB}/progress_bar/init.sh" "Converting WebP files..." --hide-cancel --disable-autoclose --limit "${TOTAL}")"
for FILE in "$@"; do
  FILE="$(readlink -m "${FILE}")"

  if [[ ! -f "${FILE}" ]] || [[ "$(file --mime-type -b "${FILE}")" != "image/webp" ]]; then
    CURRENT="$((CURRENT + 1))"
    "${LIB}/progress_bar/update.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}" --value "${CURRENT}"
    continue
  fi

  DIR="$(dirname "${FILE}")"
  BASE="$(basename "${FILE}")"
  NAME="${BASE%.*}"

  # Get amount of frames
  FRAMES="$(ffprobe -v error -select_streams v:0 -count_packets -show_entries stream=nb_read_packets -of default=nokey=1:noprint_wrappers=1 "${FILE}" 2>/dev/null || echo "1")"
  if [[ ! "${FRAMES}" =~ ^[0-9]+$ ]]; then # Some containers report "N/A" or empty; treat as 1 frame
    FRAMES=1
  fi

  # Does it have an alpha channel?
  PIX_FMT=$(ffprobe -v error -select_streams v:0 -show_entries stream=pix_fmt -of default=nokey=1:noprint_wrappers=1 "${FILE}" 2>/dev/null || echo "")
  if [[ "${PIX_FMT}" == *a* || "${PIX_FMT}" == *A* ]]; then # Formats with alpha usually have 'a' in the name (e.g. yuva420p10le)
    HAS_ALPHA="-"
  else
    HAS_ALPHA=""
  fi

  # Decide output format
  if (( "${FRAMES}" > 1 )); then # More than 1 frame? GIF
    MODE="gif"
    OUTPUT="${DIR}/${NAME}.gif"
  elif [[ -n "${HAS_ALPHA}" ]]; then # Has alpha channel? PNG
    MODE="png"
    OUTPUT="${DIR}/${NAME}.png"
  else # Fallback = JPG
    MODE="jpg"
    OUTPUT="${DIR}/${NAME}.jpg"
  fi

  # If target exists, ask user whether to overwrite
  if [[ -e "${OUTPUT}" ]]; then
    if ! "${LIB}/confirm.sh" --title "WebP converter" "File:\n\n${OUTPUT}\n\nalready exists.\n\nOverwrite it?"; then
      CURRENT="$((CURRENT + 1))"
      "${LIB}/progress_bar/update.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}" --value "${CURRENT}"
      continue
    fi
  fi

  # Perform conversion
  if [[ "${MODE}" == "gif" ]]; then
    ffmpeg -y -loglevel error -i "${FILE}" "${OUTPUT}"
  elif [[ "${MODE}" == "png" ]]; then
    ffmpeg -y -loglevel error -i "${FILE}" -frames:v 1 "${OUTPUT}"
  else # "${MODE}" == "jpg"
    ffmpeg -y -loglevel error -i "${FILE}" -frames:v 1 -qscale:v 2 "${OUTPUT}"
  fi

  if [[ -f "${OUTPUT}" ]]; then # ffmpeg succeeded
    "${LIB}/move_to_trash.sh" "${FILE}"
  fi

  CURRENT="$((CURRENT + 1))"
  "${LIB}/progress_bar/update.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}" --value "${CURRENT}"
done

"${LIB}/progress_bar/close.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}"
"${LIB}/popup.sh" --title "WebP converter" "Processed ${TOTAL} files"
