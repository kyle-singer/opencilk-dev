#!/usr/bin/env bash

INPUT_PATH="${1}"
RES_DIR="${2}/"
TARNAME="${INPUT_PATH//\//.}.tar.gz"
TARPATH="${RES_DIR}${TARNAME}"
tar -czf "${TARPATH}" "${INPUT_PATH}"
echo "Compressed to ${RES_DIR}${TARNAME}"
