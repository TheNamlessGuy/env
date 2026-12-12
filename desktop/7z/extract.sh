#!/usr/bin/env bash
set -euo pipefail

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="$(dirname "${HERE}")/_lib"

MODE="$1"
shift # remaining args are archives

if [[ -z "${MODE}" || "$#" == 0 ]]; then
  echo >&2 "Didn't specify a mode/file"
  exit 0
fi

read -r PROGRESS_SERVICE PROGRESS_OBJECT <<< "$("${LIB}/progress_bar/init.sh" "Extracting archive(s)..." --hide-cancel --disable-autoclose --limit 0)"

collision_check() {
  local ARCHIVE_PATH="$1"
  local DIR="$2"
  local IS_RAR="$3"

  while IFS= read -r REL_PATH; do
    [[ -z "${REL_PATH}" ]] && continue

    local FINAL_PATH="${DIR}/${REL_PATH}"
    if [[ -e "${FINAL_PATH}" || -L "${FINAL_PATH}" ]]; then
      return 1
    fi
  done < <(
    if [[ -n "${IS_RAR}" ]]; then
      unrar vb -- "${ARCHIVE_PATH}"
    else
      7z l -slt "${ARCHIVE_PATH}" | grep -E '^Path = ' | sed 's/^Path = //'
    fi
  )
}

extract() {
  local ARCHIVE_PATH="$1"
  local TARGET_DIR="$2"
  local IS_RAR="$3"

  if [[ -n "${IS_RAR}" ]]; then
    unrar x -- "${ARCHIVE_PATH}" "${TARGET_DIR}/"
  else
    7z x -o"${TARGET_DIR}" -- "${ARCHIVE_PATH}"
  fi
}

action_here() {
  local ARCHIVE_PATH="$1"
  local DIR="$2"
  local IS_RAR="$3"

  if ! collision_check "${ARCHIVE_PATH}" "${DIR}" "${IS_RAR}"; then
    "${LIB}/error.sh" "Contents in '${ARCHIVE_PATH}' already exist on disk - remove them and retry"
    return 1
  fi

  extract "${ARCHIVE_PATH}" "${DIR}" "${IS_RAR}"
}

action_own() {
  local ARCHIVE_PATH="$1"
  local DIR="$2"
  local IS_RAR="$3"
  local BASE="$4"

  local TARGET_DIR="${DIR}/${BASE}"
  if [[ -e "${TARGET_DIR}" ]]; then
    if ! "${LIB}/confirm.sh" --title "File extractor" "'${TARGET_DIR}' already exists - overwrite?"; then
      return 1
    fi
  else
    mkdir -p -- "${TARGET_DIR}"
  fi

  extract "${ARCHIVE_PATH}" "${TARGET_DIR}" "${IS_RAR}"
}

for ARCHIVE in "$@"; do
  ARCHIVE_PATH="$(readlink -m "${ARCHIVE}")"
  DIR="$(dirname "${ARCHIVE_PATH}")"
  NAME="$(basename "${ARCHIVE_PATH}")"
  BASE="${NAME%.*}" # strip extension

  EXT="${NAME##*.}"
  IS_RAR=""
  if [[ "${EXT}" == "rar" ]]; then
    IS_RAR="-"
  fi

  case "${MODE}" in
    here)
      if ! action_here "${ARCHIVE_PATH}" "${DIR}" "${IS_RAR}"; then
        continue
      fi
      ;;
    here_delete)
      if ! action_here "${ARCHIVE_PATH}" "${DIR}" "${IS_RAR}"; then
        continue
      fi

      "${LIB}/move_to_trash.sh" "${ARCHIVE_PATH}"
      ;;
    own)
      if ! action_own "${ARCHIVE_PATH}" "${DIR}" "${IS_RAR}" "${BASE}"; then
        continue
      fi
      ;;
    own_delete)
      if ! action_own "${ARCHIVE_PATH}" "${DIR}" "${IS_RAR}" "${BASE}"; then
        continue
      fi

      "${LIB}/move_to_trash.sh" "${ARCHIVE_PATH}"
      ;;
    *)
      echo >&2 "Unknown mode '${MODE}'"
      "${LIB}/progress_bar/close.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}"
      exit 1
      ;;
  esac
done

"${LIB}/progress_bar/close.sh" "${PROGRESS_SERVICE}" "${PROGRESS_OBJECT}"
"${LIB}/popup.sh" --title "Archive extractor" "Archive(s) extracted"
