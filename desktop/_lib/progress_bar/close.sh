#!/usr/bin/env bash

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="$(dirname "${HERE}")"

SERVICE=""
OBJECT=""

if ! QDBUS="$("${LIB}/qdbus.sh")"; then
  exit 1
fi

print_help() {
  echo "Usage: progress_bar/close.sh <service> <object>"
  echo "  -h, --help    Shows help text - like you're doing now. Hello!"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      print_help
      exit 0
      ;;
    -*)
      echo >&2 "Unknown flag '$1'"
      exit 1
      ;;
    *)
      if [[ -z "${SERVICE}" ]]; then
        SERVICE="$1"
      elif [[ -z "${OBJECT}" ]]; then
        OBJECT="$1"
      else
        echo >&2 "Too many values given - what to do with '$1'?"
        exit 1
      fi
      ;;
  esac

  shift
done

"${QDBUS}" "${SERVICE}" "${OBJECT}" close
