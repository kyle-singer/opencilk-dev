#!/usr/bin/env bash

SCRIPT_DIR=$(dirname "${0}")
SCRIPT_DIR=$(realpath "${SCRIPT_DIR}")

cd ${SCRIPT_DIR}

python3 -m venv ./data-proc-env
source data-proc-env/bin/activate

pip install pandas scipy jinja2
