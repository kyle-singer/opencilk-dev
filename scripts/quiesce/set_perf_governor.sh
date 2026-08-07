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
      echo "${1} [--force-save-state] [-h]"
      echo ""
      echo "  --force-save-state Overwrite the saved online state of cores,"
      echo "                     even if the file ${SAVED_GOVERNOR_FILE}"
      echo "                     already exists."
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
    --force-save-state)
      rm -f ${SAVED_GOVERNOR_FILE}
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

for cpu in $(grep "processor" /proc/cpuinfo | awk '{print $3}'); do 
  cpufile=/sys/devices/system/cpu/cpu${cpu}/cpufreq/scaling_governor

  if [ ${STORE_INITIAL_STATE} -eq 1 ]; then
      OUTPUT="${cpu}:$(cat ${cpufile})"
      printf "${OUTPUT}\0" >> ${SAVED_GOVERNOR_FILE}
  fi
  echo "Setting governor for CPU ${cpu} to performance"
  echo performance | sudo tee ${cpufile} > /dev/null
done
