#!/usr/bin/env bash

set -e
set -u
set -o pipefail

SCRIPTNAME="${0}"
DIR=$(dirname ${SCRIPTNAME})
cd ${DIR}

source .ht.conf

COWARDLY=1

print_usage() {
      echo "USAGE:"
      echo "${1} [--brave] [-h]"
      echo ""
      echo "  --brave            Don't exit if core 0 comes up as a secondary"
      echo "                     hyper thread (shouldn't ever happen...)"
      echo "  --help | -h | -?   Print this message and exit"
      echo ""
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --brave)
      COWARDLY=0
      shift
      ;;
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

while IFS=: read -r -d '' cpunum state; do
    if [ ${cpunum} -eq 0 ] && [ ${COWARDLY} -eq 1 ]; then
      echo "Being cowardly and refusing to modify hyperthreads because core 0 was among them"
      exit 1
    fi

    if [ ${state} -eq 1 ]; then
      echo "Enabling logical core ${cpunum}..."
    else
      echo "Disabling logical core ${cpunum}..."
    fi

    echo ${state} | sudo tee /sys/devices/system/cpu/cpu${cpunum}/online > /dev/null

done < ${SAVED_HT_FILE}
