#!/usr/bin/env bash

set -e
set -u
set -o pipefail

SCRIPTNAME="${0}"
DIR=$(dirname ${SCRIPTNAME})
cd ${DIR}

source .numabalance.conf

print_usage() {
      echo "USAGE:"
      echo "${1} [--force-save-state] [-h]"
      echo ""
      echo "  --force-save-state Overwrite the saved online state of cores,"
      echo "                     even if the file ${SAVED_NUMABALANCE_FILE}"
      echo "                     already exists."
      echo "  --help | -h | -?   Print this message and exit"
      echo ""
}

STORE_INITIAL_STATE=1
if [ -f ${SAVED_NUMABALANCE_FILE} ]; then
  STORE_INITIAL_STATE=0
fi

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --force-save-state)
      rm -f ${SAVED_NUMABALANCE_FILE}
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

if [ ${STORE_INITIAL_STATE} -eq 1 ]; then
  sysctl -n kernel.numa_balancing > ${SAVED_NUMABALANCE_FILE}
fi
sudo sysctl kernel.numa_balancing=0 > /dev/null
