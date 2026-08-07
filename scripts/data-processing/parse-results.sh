#!/usr/bin/env bash

set -e
set -u
set -o pipefail

SCRIPT_DIR=$(dirname "${0}")
SCRIPT_DIR=$(realpath "${SCRIPT_DIR}")
cd ${SCRIPT_DIR}

PARSE_DIR="../../latest-complete"

print_usage() {
      echo "USAGE:"
      echo "${1} [--dir] [-h]"
      echo ""
      echo "  --dir <dirname>         Parse the results in <dirname>, instead of"
      echo "                          the results from ../../latest-complete"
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

source ./setup-env.sh

echo "Generating results.csv and results.pdf..."
if [ ${DISCARD_COUNT} -ne 0 ]; then
  echo "Discard the first ${DISCARD_COUNT} samples..." | tee results.csv
fi
python -B ./print_tables.py ${PARSE_DIR} ${DISCARD_COUNT}
if [ ${DISCARD_COUNT} -ne 0 ]; then
  echo "Only the first ${DISCARD_COUNT} samples..." | tee -a results.csv
  python -B ./print_tables.py ${PARSE_DIR} 0 -${DISCARD_COUNT}
  echo "All samples..." | tee -a results.csv
  python -B ./print_tables.py ${PARSE_DIR}
fi

pdflatex fig-time-thrd.tex
mv fig-time-thrd.pdf ${PARSE_DIR}/results.pdf
rm fig-time-thrd*
mv results.csv ${PARSE_DIR}/results.csv
