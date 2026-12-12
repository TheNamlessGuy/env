#!/usr/bin/env bash

if command -v qdbus-qt6 &>/dev/null; then
  echo "qdbus-qt6"
elif command -v qdbus &>/dev/null; then
  echo "qdbus"
else
  echo >&2 "Couldn't find a valid qdbus version"
  exit 1
fi
