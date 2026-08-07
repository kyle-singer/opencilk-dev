#!/usr/bin/env bash

# Set the working directory to the directory holding this script
SCRIPT_DIR=$(dirname "${0}")
SCRIPT_DIR=$(realpath "${SCRIPT_DIR}")
cd ${SCRIPT_DIR}

: ${CFG_NAME:="bench.conf"}

DEST_DIR="latest-complete"
CORE_LIST=""

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --config)
      shift
      CFG_NAME="${1}"
      shift
      ;;
    --dest-dir)
      shift
      DEST_DIR="${1}"
      shift
      ;;
    --core-list)
      shift
      CORE_LIST=${1}
      shift
      ;;
    *)
      echo "Unknown option ${1}"
      exit 1
      ;;
  esac
done

source ${CFG_NAME}
source parse_hts.sh

if [ -z "${CORE_LIST}" ]; then
  CORE_LIST=$(echo ${CORE_COUNTS} | sed 's/ /, /g')
fi

PY_CORE_LIST="[ ${CORE_LIST} ]"

echo "core_counts : list[int] = ${PY_CORE_LIST}" | tee ${DEST_DIR}/bench_cfg.py
echo "cores_per_socket : int = ${CORES_PER_SOCKET}" | tee -a ${DEST_DIR}/bench_cfg.py
echo "cilk5_benches : list[str] = \"${CILK5_BENCHES}\".split(' ')" | tee -a ${DEST_DIR}/bench_cfg.py
echo "rts_versions : list[str] = \"${VERSIONS}\".split(' ')" | tee -a ${DEST_DIR}/bench_cfg.py

echo "Storing in ${DEST_DIR}/bench_cfg.py)"
