# It is STRONGLY recommended not to run as root, but if sudo is necessary set
# SUDO=sudo to prepend sudo to the benchmark commands.
SUDO= #sudo
TASKSET="taskset -c ${TASKSET_CPUS}"

LOGPREFIX="${NCPUS}P"
LOGPREFIX+="/$(date +%Y-%m-%d-%H-%M-%S)/"
LOGPREFIX=${LOGPREFIX//\./p}

report_err() {
    trap - ERR

    echo "${LOGPREFIX}" >> last_failed_run.log

    exit -1
}

trap 'report_err' ERR

CILK_VAR_SETTINGS="CILK_NWORKERS=${NCPUS}"

BINARY_NAME=curr-bench
EXEC_BIN="./${BINARY_NAME}"
