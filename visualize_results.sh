#!/usr/bin/env bash

SCRIPTNAME="${0}"

print_usage() {
      echo "USAGE:"
      echo "${1} [--dir] [-h]"
      echo ""
      echo "  --dir <dirname>    Visualize the results in <dirname>, instead of"
      echo "                     the results from latest-complete"
      echo "  --file <file>      Visualize the csv in file <file>"
      echo "  --help | -h | -?   Print this message and exit"
      echo ""
}

VIS_DIR=latest-complete
VIS_FILE=results.csv

PAGER=more
if which less 2>&1 > /dev/null; then
  PAGER="less -S"
fi

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --dir)
      shift
      VIS_DIR=${1}
      shift
      ;;
    --file)
      shift
      VIS_FILE=${1}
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

column -s, -t ${VIS_DIR}/${VIS_FILE} | ${PAGER}
