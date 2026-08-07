#!/usr/bin/env bash

set -e
set -u
set -o pipefail

SCRIPT_DIR=$(dirname "${0}")
SCRIPT_DIR=$(realpath "${SCRIPT_DIR}")
REPO_ROOT=$(dirname $(dirname "${SCRIPT_DIR}"))

cd ${SCRIPT_DIR}

BENCH_SRC_ROOT="${REPO_ROOT}/src/bench"
CILK5_ROOT="${REPO_ROOT}/build/cilkbench/cilk5"

source parse_args.sh
source "${CONFIG_FILE}"
: ${CILK5_CONF:=cilk5.conf}
source "${CILK5_CONF}"

source ready_vars.sh

LOGDIR=cilk5
LOGPREFIX="${LOGDIR}/${LOGPREFIX}"

mkdir -p "${LOGPREFIX}"
cp "${CONFIG_FILE}" "${LOGPREFIX}/"

# Make sure an old binary isn't sitting around
rm -f ${EXEC_BIN}

for vsn in ${VERSIONS}; do
  VSN_PATH=${CILK5_ROOT}/${vsn}

  for bench in ${CILK5_BENCHES}; do
    BENCH_PATH=${VSN_PATH}/${bench}

    # If bench is in the BENCH_TO_BINNAME dictionary, then the bench name is
    # not the name of the binary
    if [[ -v BENCH_TO_BINNAME[${bench}] ]]; then
      BENCH_PATH=${VSN_PATH}/${BENCH_TO_BINNAME[${bench}]}
    fi

    # Normalize the path to the binaries
    cp "${BENCH_PATH}" ${EXEC_BIN}

    LOGFILE="${LOGPREFIX}${vsn}-${bench}.log"
    date | tee -a "${LOGFILE}"

    bench_cmd="env -i ${CILK_VAR_SETTINGS} ${SUDO} ${TASKSET} ${EXEC_BIN} \
        ${BENCH_TO_ARGS[${bench}]}"

    set -x
      bash -c "${bench_cmd}" |& tee -a "${LOGFILE}"
    set +x

    rm -f ${EXEC_BIN}

  done # for bench
done # for vsn

echo "${LOGPREFIX}" | tee -a last_successful_run.log

if [ ${CREATE_TAR} -eq 1 ]; then
  ./create-tar.sh "${LOGPREFIX}" "${LOGDIR}"
fi
