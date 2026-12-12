#!/usr/bin/env bash

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="$(dirname "${HERE}")"

LIMIT=100
STARTING_VALUE=0
MESSAGE=""
HIDE_CANCEL=""
DISABLE_AUTOCLOSE=""

if ! QDBUS="$("${LIB}/qdbus.sh")"; then
  exit 1
fi

print_help() {
  echo "Usage: progress_bar/init.sh <message> [<flags>]"
  echo "  -h, --help                  Shows help text - like you're doing now. Hello!"
  echo "  --limit <limit>             Sets the upper value limit (default: 100)"
  echo "  --starting-value <value>    Sets the starting value (default: 0)"
  echo "  --hide-cancel               Hides the cancel button"
  echo "  --disable-autoclose         Ensures the dialog doesn't automatically close when the limit is reached"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      print_help
      exit 0
      ;;
    --limit)
      if [[ -z "$2" || "$2" == -* ]]; then
        echo >&2 "--limit requires a parameter"
        exit 1
      fi

      LIMIT="$2"
      shift
      ;;
    --starting-value)
      if [[ -z "$2" || "$2" == -* ]]; then
        echo >&2 "--starting-value requires a parameter"
        exit 1
      fi

      STARTING_VALUE="$2"
      shift
      ;;
    --hide-cancel)
      HIDE_CANCEL="-"
      ;;
    --disable-autoclose)
      DISABLE_AUTOCLOSE="-"
      ;;
    -*)
      echo >&2 "Unknown flag '$1'"
      exit 1
      ;;
    *)
      MESSAGE="$1"
      ;;
  esac

  shift
done

if [[ -z "${MESSAGE}" ]]; then
  print_help
  exit 1
fi

read -r SERVICE OBJECT <<< "$(kdialog --progressbar "${MESSAGE}" "${LIMIT}")"

cleanup() {
  "${QDBUS}" "${SERVICE}" "${OBJECT}" close || true
}
trap cleanup EXIT SIGINT SIGTERM

if [[ -n "${HIDE_CANCEL}" ]]; then
  "${QDBUS}" "${SERVICE}" "${OBJECT}" showCancelButton false || exit 1
fi
if [[ -n "${DISABLE_AUTOCLOSE}" ]]; then
  "${QDBUS}" "${SERVICE}" "${OBJECT}" Set "" autoClose false || exit 1
fi

"${QDBUS}" "${SERVICE}" "${OBJECT}" Set "" value "${STARTING_VALUE}"

trap - EXIT SIGINT SIGTERM

echo "${SERVICE} ${OBJECT}"
