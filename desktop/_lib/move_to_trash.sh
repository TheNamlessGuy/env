#!/usr/bin/env bash

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="${HERE}"

print_help() {
  echo "Usage: move_to_trash.sh <file>"
}

if [[ -z "$1" ]]; then
  print_help
  exit 1
fi

FILE="$(readlink -m "$1")"

if command -v kioclient &>/dev/null; then
  kioclient move "${FILE}" trash:/ && exit 0
fi

if command -v kioclient5 &>/dev/null; then
  kioclient5 move "${FILE}" trash:/ && exit 0
fi

if command -v gio &>/dev/null; then
  gio trash "${FILE}" && exit 0
fi

if command -v trash-put &>/dev/null; then
  trash-put "${FILE}" && exit 0
fi

"${LIB}/error.sh" "Failed to move '${FILE}' to trash"
exit 1
