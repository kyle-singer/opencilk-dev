#!/usr/bin/env bash

set -e
set -u
set -o pipefail

SCRIPTNAME="${0}"
DIR=$(dirname ${SCRIPTNAME})
cd ${DIR}

INTEL_NO_TURBO_FILE=/sys/devices/system/cpu/intel_pstate/no_turbo
AMD_CPB_BOOST_FILE=/sys/devices/system/cpu/amd_pstate/cpb_boost
AMD_CPUFREQ_BOOST_FILE=/sys/devices/system/cpu/cpufreq/boost

CORRECT_BOOST_FILE=""
BOOST_OFF_VAL=0

SCRIPTNAME=${0}

source .boost.conf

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
if [ -f ${SAVED_BOOST_FILE} ]; then
  STORE_INITIAL_STATE=0
fi

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --force-save-state)
      rm -f ${SAVED_BOOST_FILE}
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

if [ -f ${INTEL_NO_TURBO_FILE} ]; then
  CORRECT_BOOST_FILE=${INTEL_NO_TURBO_FILE}
  BOOST_OFF_VAL=1
elif [ -f ${AMD_CPB_BOOST_FILE} ]; then
  CORRECT_BOOST_FILE=${AMD_CPB_BOOST_FILE}
  BOOST_OFF_VAL=0
  echo 0 | sudo tee ${AMD_CPB_BOOST_FILE} > /dev/null
elif [ -f ${AMD_CPUFREQ_BOOST_FILE} ]; then
  CORRECT_BOOST_FILE=${AMD_CPUFREQ_BOOST_FILE}
  BOOST_OFF_VAL=0
else
  echo "WARNING: Unable to disable turbo boost from ${0}"
fi

if [ -n ${CORRECT_BOOST_FILE} ]; then
  if [ ${STORE_INITIAL_STATE} -eq 1 ]; then
    cat ${CORRECT_BOOST_FILE} > ${SAVED_BOOST_FILE}
  fi
  echo "Turning off boost/TurboBoost..."
  echo ${BOOST_OFF_VAL} | sudo tee ${CORRECT_BOOST_FILE} > /dev/null
fi
