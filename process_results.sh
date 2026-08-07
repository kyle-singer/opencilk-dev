#!/usr/bin/env bash

set -e
set -u
set -o pipefail

PARSE_DIR="latest-complete"

print_usage() {
      echo "USAGE:"
      echo "${1} [--dir] [-h]"
      echo ""
      echo "  --dir <dirname>         Parse the results in <dirname>, instead of"
      echo "                          the results from latest-complete"
      echo "  --discard-count <count> Discard <count> data points from the"
      echo "                          raw data when calculating statistics."
      echo "                          The discarded data will be used for a"
      echo "                          second table in the file, and an aggregate"
      echo "                          will be output in a third."
      echo "  --help | -h | -?        Print this message and exit"
      echo ""
}

DISCARD_COUNT=0

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --dir)
      shift
      PARSE_DIR=${1}
      shift
      ;;
    --discard-count)
      shift
      DISCARD_COUNT=${1}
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

cd scripts/data-processing
if [[ ${PARSE_DIR} =~ ^/ ]]; then
  ./parse-results.sh --dir ${PARSE_DIR} --discard-count ${DISCARD_COUNT}
else
  ./parse-results.sh --dir ../../${PARSE_DIR} --discard-count ${DISCARD_COUNT}
fi

echo "Done parsing results"
