#!/usr/bin/env bash

set -e
set -u
set -o pipefail

SCRIPTNAME="${0}"
DIR=$(dirname ${SCRIPTNAME})
cd ${DIR}

source .governor.conf

print_usage() {
      echo "USAGE:"
      echo "${1} [-h]"
      echo ""
      echo "  --help | -h | -?   Print this message and exit"
      echo ""
}

STORE_INITIAL_STATE=1
if [ -f ${SAVED_GOVERNOR_FILE} ]; then
  STORE_INITIAL_STATE=0
fi

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --help|-h|-?)
      print_usage "${SCRIPTNAME}"
      exit 0
      ;;
    *)
      echo "Unknown option ${1}"
      print_usage "${SCRIPTNAME}"
      exit 1
      ;;
  esac
done

while IFS=: read -r -d '' cpu governor; do
  cpufile=/sys/devices/system/cpu/cpu${cpu}/cpufreq/scaling_governor
  echo "Setting governor for CPU ${cpu} to ${governor}"
  echo ${governor} | sudo tee ${cpufile} > /dev/null
done < ${SAVED_GOVERNOR_FILE}
