#!/usr/bin/env bash

set -e
set -u
set -o pipefail

PARSE_DIR="latest-complete"

print_usage() {
      echo "USAGE:"
      echo "${1} [--dir] [-h]"
      echo ""
      echo "  --dir <dirname>    Parse the results in <dirname>, instead of"
      echo "                     the results from latest-complete"
      echo "  --help | -h | -?   Print this message and exit"
      echo ""
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --dir)
      shift
      PARSE_DIR=${1}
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
  ./parse-results.sh --dir ${PARSE_DIR}
else
  ./parse-results.sh --dir ../../${PARSE_DIR}
fi

echo "Done parsing results"
