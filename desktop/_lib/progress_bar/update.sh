#!/usr/bin/env bash

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
LIB="$(dirname "${HERE}")"

SERVICE=""
OBJECT=""
VALUE=""
TEXT=""

if ! QDBUS="$("${LIB}/qdbus.sh")"; then
  exit 1
fi

print_help() {
  echo "Usage: progress_bar/update.sh <service> <object> [<flags>]"
  echo "  -h, --help        Shows help text - like you're doing now. Hello!"
  echo " --value <value>    Sets the new progress value"
  echo " --text <text>      Sets the new text"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      print_help
      exit 0
      ;;
    --value)
      if [[ -z "$2" || "$2" == -* ]]; then
        echo >&2 "--value requires a parameter"
        exit 1
      fi

      VALUE="$2"
      shift
      ;;
    --text)
      if [[ -z "$2" || "$2" == -* ]]; then
        echo >&2 "--text requires a parameter"
        exit 1
      fi

      TEXT="$2"
      shift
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

if [[ -z "${SERVICE}" || -z "${OBJECT}" ]]; then
  print_help
  exit 1
elif [[ -z "${VALUE}" && -z "${TEXT}" ]]; then
  echo >&2 "You have to specify at least one of --value and --text"
  exit 1
fi

if [[ -n "${VALUE}" ]]; then
  "${QDBUS}" "${SERVICE}" "${OBJECT}" Set "" value "${VALUE}"
fi
if [[ -n "${TEXT}" ]]; then
  "${QDBUS}" "${SERVICE}" "${OBJECT}" setLabelText "${TEXT}"
fi
