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
      echo "  --dir <dirname>    Parse the results in <dirname>, instead of"
      echo "                     the results from ../../latest-complete"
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

source ./setup-env.sh

echo "Generating results.csv and results.pdf..."
python -B ./print_tables.py ${PARSE_DIR}

pdflatex fig-time-thrd.tex
mv fig-time-thrd.pdf ${PARSE_DIR}/results.pdf
rm fig-time-thrd*
mv results.csv ${PARSE_DIR}/results.csv
