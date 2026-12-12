#!/usr/bin/env bash

MESSAGE=""
TITLE=""

print_help() {
  echo "Usage: confirm.sh <message> [<flags>]"
  echo "  -h, --help         Shows help text - like you're doing now. Hello!"
  echo "  --title <title>    Sets the title of the dialog"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      print_help
      exit 0
      ;;
    --title)
      if [[ -z "$2" || "$2" == -* ]]; then
        echo >&2 "--title requires a parameter"
        exit 1
      fi

      TITLE="$2"
      shift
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

if kdialog --title "${TITLE}" --warningyesno "${MESSAGE}"; then
  exit 0
else
  exit 1
fi
