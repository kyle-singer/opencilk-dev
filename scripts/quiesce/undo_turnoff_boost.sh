#!/usr/bin/env bash

INTEL_NO_TURBO_FILE=/sys/devices/system/cpu/intel_pstate/no_turbo
AMD_CPB_BOOST_FILE=/sys/devices/system/cpu/amd_pstate/cpb_boost
AMD_CPUFREQ_BOOST_FILE=/sys/devices/system/cpu/cpufreq/boost

CORRECT_BOOST_FILE=""
BOOST_OFF_VAL=0

SCRIPTNAME=${0}
DIR=$(dirname ${SCRIPTNAME})
cd ${DIR}

source .boost.conf

print_usage() {
      echo "USAGE:"
      echo "${1} [-h]"
      echo ""
      echo "  --help | -h | -?   Print this message and exit"
      echo ""
}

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
fi

if [ -n ${CORRECT_BOOST_FILE} ]; then
  SAVED_VAL=$(cat ${SAVED_BOOST_FILE})
  if [ ${SAVED_VAL} -eq ${BOOST_OFF_VAL} ]; then
    echo "Turning off boost/TurboBoost..."
  else
    echo "Turning on boost/TurboBoost..."
  fi
  echo ${SAVED_VAL} | sudo tee ${CORRECT_BOOST_FILE} > /dev/null
fi
