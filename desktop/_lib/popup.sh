#!/usr/bin/env bash

MESSAGE=""
TITLE=""
TTL=3

print_help() {
  echo "Usage: popup.sh <message> [<flags>]"
  echo "  -h, --help         Shows help text - like you're doing now. Hello!"
  echo "  --title <title>    Set the title of the popup"
  echo "  --ttl <second>     Set how long the popup should live, in seconds (default: 3)"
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
    --ttl)
      if [[ -z "$2" || "$2" == -* ]]; then
        echo >&2 "--ttl requires a parameter"
        exit 1
      fi

      TTL="$2"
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

kdialog --title "${TITLE}" --passivepopup "${MESSAGE}" "${TTL}"
