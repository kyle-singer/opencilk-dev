#!/usr/bin/env bash


push_to_mobile() {
    local token=$(cat pushover_token.txt)
    local ukey=$(cat pushover_ukey.txt)
    local title="${1}"
    local msg="${2}"
    curl -s --form-string "token=${token}" --form-string "user=${ukey}" --form-string "title=${title}" --form-string "message=${msg}" https://api.pushover.net/1/messages.json 2>&1 > /dev/null
}

push_to_mobile "${1}" "${2}"
