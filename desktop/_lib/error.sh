#!/usr/bin/env bash

MESSAGE=""

print_help() {
  echo "Usage: error.sh <message> [<flags>]"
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
      MESSAGE="$1"
      ;;
  esac

  shift
done

if [[ -z "${MESSAGE}" ]]; then
  print_help
  exit 1
fi

kdialog --error "${MESSAGE}"
