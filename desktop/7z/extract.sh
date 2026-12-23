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
  local TYPE="$3"

  while IFS= read -r REL_PATH; do
    [[ -z "${REL_PATH}" ]] && continue

    local FINAL_PATH="${DIR}/${REL_PATH}"
    if [[ -e "${FINAL_PATH}" || -L "${FINAL_PATH}" ]]; then
      return 1
    fi
  done < <(
    case "${TYPE}" in
      rar)
        unrar vb -- "${ARCHIVE_PATH}"
        ;;
      targz)
        7z x -so -- "${ARCHIVE_PATH}" | 7z l -slt -si -ttar | grep -E '^Path = ' | tail -n +2 | sed 's/^Path = //'
        ;;
      7z)
        7z l -slt "${ARCHIVE_PATH}" | grep -E '^Path = ' | tail -n +2 | sed 's/^Path = //'
        ;;
      *)
        "${LIB}/error.sh" "collision_check() internal: Unknown type '${TYPE}'"
        ;;
    esac
  )
}

extract() {
  local ARCHIVE_PATH="$1"
  local TARGET_DIR="$2"
  local TYPE="$3"

  case "${TYPE}" in
    rar)
      unrar x -- "${ARCHIVE_PATH}" "${TARGET_DIR}/"
      ;;
    targz)
      7z x -so -- "${ARCHIVE_PATH}" | 7z x -si -ttar -o"${TARGET_DIR}"
      ;;
    7z)
      7z x -o"${TARGET_DIR}" -- "${ARCHIVE_PATH}"
      ;;
    *)
      "${LIB}/error.sh" "extract() internal: Unknown type '${TYPE}'"
      ;;
  esac
}

action_here() {
  local ARCHIVE_PATH="$1"
  local DIR="$2"
  local TYPE="$3"

  if ! collision_check "${ARCHIVE_PATH}" "${DIR}" "${TYPE}"; then
    "${LIB}/error.sh" "Contents in '${ARCHIVE_PATH}' already exist on disk - remove them and retry"
    return 1
  fi

  extract "${ARCHIVE_PATH}" "${DIR}" "${TYPE}"
}

action_own() {
  local ARCHIVE_PATH="$1"
  local DIR="$2"
  local TYPE="$3"
  local BASE="$4"

  local TARGET_DIR="${DIR}/${BASE}"
  if [[ -e "${TARGET_DIR}" ]]; then
    if ! "${LIB}/confirm.sh" --title "File extractor" "'${TARGET_DIR}' already exists - overwrite?"; then
      return 1
    fi

    "${LIB}/move_to_trash.sh" "${TARGET_DIR}"
  fi

  mkdir -p -- "${TARGET_DIR}"
  extract "${ARCHIVE_PATH}" "${TARGET_DIR}" "${TYPE}"
}

for ARCHIVE in "$@"; do
  ARCHIVE_PATH="$(readlink -m "${ARCHIVE}")"
  DIR="$(dirname "${ARCHIVE_PATH}")"
  NAME="$(basename "${ARCHIVE_PATH}")"

  LOWER_NAME="${NAME,,}"
  if [[ "${LOWER_NAME}" == *.tar.gz ]]; then
    TYPE="targz"
    BASE="${NAME%.*.*}" # strip both .tar and .gz
  elif [[ "${LOWER_NAME}" == *.tgz ]]; then
    TYPE="targz"
    BASE="${NAME%.*}"
  elif [[ "${LOWER_NAME}" == *.rar ]]; then
    TYPE="rar"
    BASE="${NAME%.*}"
  else
    TYPE="7z"
    BASE="${NAME%.*}"
  fi

  case "${MODE}" in
    here)
      if ! action_here "${ARCHIVE_PATH}" "${DIR}" "${TYPE}"; then
        continue
      fi
      ;;
    here_delete)
      if ! action_here "${ARCHIVE_PATH}" "${DIR}" "${TYPE}"; then
        continue
      fi

      "${LIB}/move_to_trash.sh" "${ARCHIVE_PATH}"
      ;;
    own)
      if ! action_own "${ARCHIVE_PATH}" "${DIR}" "${TYPE}" "${BASE}"; then
        continue
      fi
      ;;
    own_delete)
      if ! action_own "${ARCHIVE_PATH}" "${DIR}" "${TYPE}" "${BASE}"; then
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
