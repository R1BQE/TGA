#!/bin/bash
set -e

cd Telegram
./configure.sh "$@"

BUILD_ARGS=(--config "${CONFIG:-Release}")
if [[ "${VERBOSE:-0}" == "1" ]]; then
    BUILD_ARGS+=(--verbose)
fi
if [[ "${KEEP_GOING:-0}" == "1" ]]; then
    BUILD_ARGS+=(-- -k 0)
fi

cmake --build ../out "${BUILD_ARGS[@]}"
