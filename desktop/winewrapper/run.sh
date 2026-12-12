#!/usr/bin/env bash

HERE="$(dirname $(readlink -m "${BASH_SOURCE[0]}"))"
BASH_DIR="${HERE}/../../bash"

# Load the function definition
source "${BASH_DIR}/winewrapper.sh"

# Call the function with all arguments passed from Dolphin
winewrapper "$@"
