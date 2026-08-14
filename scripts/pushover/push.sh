#!/usr/bin/env bash

SCRIPT=${0}
SCRIPT_NAME=$(basename "${SCRIPT}")
SCRIPT_DIR=$(dirname "${SCRIPT}")
SCRIPT_DIR=$(realpath "${SCRIPT_DIR}")

push_to_mobile() {
    local token=$(cat ${SCRIPT_DIR}/pushover_token.txt)
    local ukey=$(cat ${SCRIPT_DIR}/pushover_ukey.txt)
    local title="${1}"
    local msg="${2}"
    curl -s --form-string "token=${token}" --form-string "user=${ukey}" --form-string "title=${title}" --form-string "message=${msg}" https://api.pushover.net/1/messages.json 2>&1 > /dev/null
}

push_to_mobile "${1}" "${2}"
