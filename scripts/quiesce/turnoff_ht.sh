#!/usr/bin/env bash

set -e
set -u
set -o pipefail

SCRIPTNAME="${0}"
DIR=$(dirname ${SCRIPTNAME})
cd ${DIR}

source .ht.conf

SCRIPTNAME="${0}"

COWARDLY=1

print_usage() {
      echo "USAGE:"
      echo "${1} [--brave] [--force-save-state] [-h]"
      echo ""
      echo "  --brave            Don't exit if core 0 comes up as a secondary"
      echo "                     hyper thread (shouldn't ever happen...)"
      echo "  --force-save-state Overwrite the saved online state of cores,"
      echo "                     even if the file ${SAVED_HT_FILE}"
      echo "                     already exists."
      echo "  --help | -h | -?   Print this message and exit"
      echo ""
}

STORE_INITIAL_STATE=1
if [ -f ${SAVED_HT_FILE} ]; then
  STORE_INITIAL_STATE=0
fi

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --brave)
      COWARDLY=0
      shift
      ;;
    --force-save-state)
      rm -f ${SAVED_HT_FILE}
      STORE_INITIAL_STATE=1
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

for cpunum in $(cat /sys/devices/system/cpu/cpu*/topology/thread_siblings_list | tr '-' ',' | cut -s -d',' -f2- | tr ',' '\n' | sort -un)
do
  if [ ${cpunum} -eq 0 ] && [ ${COWARDLY} -eq 1 ]; then
    echo "Being cowardly and refusing to turn off hyperthreads because core 0 was among them"
    exit 1
  fi

  echo "Disabling logical core ${cpunum}..."
  if [ ${STORE_INITIAL_STATE} -eq 1 ]; then
    OUTPUT="${cpunum}:$(cat /sys/devices/system/cpu/cpu${cpunum}/online)"
    printf "${OUTPUT}\0" >> ${SAVED_HT_FILE}
  fi
  echo 0 | sudo tee /sys/devices/system/cpu/cpu${cpunum}/online > /dev/null
done
