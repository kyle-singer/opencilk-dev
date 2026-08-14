#!/usr/bin/env bash

set -e
set -u
set -o pipefail

# Set the working directory to the directory holding this script
SCRIPT=${0}
SCRIPT_NAME=$(basename "${SCRIPT}")
SCRIPT_DIR=$(dirname "${SCRIPT}")
SCRIPT_DIR=$(realpath "${SCRIPT_DIR}")
BENCHMARKING_DIR=${SCRIPT_DIR}/scripts/benchmarking

cd ${BENCHMARKING_DIR}

: ${CFG_PATH:=${BENCHMARKING_DIR}/bench.conf}

# Get the number of physical cores (NCORES), and a list of logical core IDs that
# have unique physical cores (USABLE_CORES). USABLE_CORES contains only the
# lowest logical core ID for a given physical core.
source parse_hts.sh

# Run on 1 core, NCORES/4, NCORES/2, and NCORES
#CORE_COUNTS="1 $((${NCORES}/4)) $((${NCORES}/2)) ${NCORES}"
#CORE_COUNTS="1 $(seq 2 2 ${NCORES})"

# By default, we replace any pre-existing per-core config files. If we need to
# modify tasksets and other values, me don't want to replace the pre-existing
# configs. If REPLACE_CFGS=0, then we will not replace any existing files with
# new, auto-generated configs.
REPLACE_CFGS=1

print_usage() {
      echo "USAGE:"
      echo "${1} [--config <config>] [--no-replace-cfgs] [--read-energy] [--smoke] [-h]"
      echo ""
      echo "  --help | -h | -?  Print this message and exit"
      echo "  --config <config> Instead of bench.conf, use <config>. The path"
      echo "                    to <config> is relative to scripts/benchmarking."
      echo "                    This flag is overriden by --smoke if passed"
      echo "                    before --smoke"
      echo "  --no-replace-cfgs Do not replace the old per-core configs, if any"
      echo "                    exist."
      echo "  --run-count <n>   Configure the number of samples to collect from"
      echo "                    each benchmark. Default depends on config, but"
      echo "                    is 20 for the unmodified bench.conf and 2 for"
      echo "                    the unmodified smoke.conf. May not have any"
      echo "                    effect when used with --no-replace-cfgs."
      echo "  --warm-count <n>  Configure the number of warmup runs before"
      echo "                    collecting results. The default is 3 for the"
      echo "                    unmodified bench.conf and 1 for the unmodified"
      echo "                    smoke.conf. May not have any effect when used" 
      echo "                    with --no-replace-cfgs."
      echo "  --smoke           Run the much shorter smoke test by loading"
      echo "                    scripts/benchmarking/smoke.conf as the config;"
      echo "                    is overriden by --config if passed before"
      echo "                    --config."
      echo ""
}

RUN_COUNT_OVERRIDE=""
WARM_COUNT_OVERRIDE=""

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --config)
      shift
      CFG_PATH=${SCRIPT_DIR}/${1}
      shift
      ;;
    --no-replace-cfgs)
      REPLACE_CFGS=0
      shift
      ;;
    --run-count)
      shift
      RUN_COUNT_OVERRIDE=${1}
      shift
      ;;
    --warm-count)
      shift
      WARM_COUNT_OVERRIDE=${1}
      shift
      ;;
    --smoke)
      CFG_PATH="${SCRIPT_DIR}/scripts/benchmarking/smoke.conf"
      shift
      ;;
    --help|-h|-?)
      print_usage "${SCRIPT}"
      exit 0
      ;;
    *)
      echo "Unknown option ${1}"
      echo ""
      print_usage "${SCRIPT}"
      exit 1
      ;;
  esac
done

source ${CFG_PATH}

# Copy the stdout and stderr files; we change them later for logging
exec {orig_stdout}>&1
exec {orig_stderr}>&2

# Log this script's stdout and stderr to LOGFILE
LOGFILE="${SCRIPT_DIR}/${SCRIPT_NAME}.log"

# void make_cfg(string src_fname, int P);
# Generates a config file that specifies the number of cores to use (P), as well
# as the specific core ids for use with taskset in pinning the benchmarks. The
# generated config will source (include) the configs from src_fname.
make_cfg() {
  src_path="${1}"
  src_fname=$(basename ${src_path})
  src_dirpath=$(dirname "${src_path}")
  src_dirpath=$(realpath "${src_dirpath}")

  P=${2}
  P_CFG_NAME=${src_dirpath}/${P}p-${src_fname}
  RUN_LINE=""
  if [ -n "${RUN_COUNT_OVERRIDE}" ]; then
    RUN_LINE="RUN_COUNT=${RUN_COUNT_OVERRIDE}"
  fi
  WARM_LINE=""
  if [ -n "${WARM_COUNT_OVERRIDE}" ]; then
    WARM_LINE="WARMUP_COUNT=${WARM_COUNT_OVERRIDE}"
  fi

# If the file doesn't already exist (in case we need to muck with the taskset,
# or other configs specific to this core count), or if the user specified they
# want to generate new configs, create a new config file.
if [ ! -f ${P_CFG_NAME} ] || [ ${REPLACE_CFGS} -eq 1 ]; then
TASKSET_ARR=("${USABLE_CORES[@]}")
if [ ${P} -lt ${#USABLE_CORES[@]} ]; then
  TASKSET_ARR=("${USABLE_CORES[@]:0:P}")
fi
TASKSET_STR=$(IFS=,; echo "${TASKSET_ARR[*]}")
cat << EOF > ${P_CFG_NAME}
source ${src_path}
${RUN_LINE}
${WARM_LINE}
TASKSET_CPUS=${TASKSET_STR}
NCPUS=${P}
EOF
fi

}

BEGIN_DATE=$(date +%Y-%m-%d-%H-%M-%S)

# Backup old files, if there are any
BKUP_DIR=bkups/${BEGIN_DATE}
for f in cilk5 last_successful_run.log last_failed_run.log; do
  if [ -e ${f} ]; then
    mkdir -p ${BKUP_DIR}
    DEST=${BKUP_DIR}/${f}
    echo "Backing up old ${f} to ${DEST}"
    mv ${f} ${DEST}
  fi
done

# If there is already a log file, either back that up (if anything else was also
# backed up) or clear out the file
if [ -e ${LOGFILE} ]; then
  if [ -d ${BKUP_DIR} ]; then
    mv ${LOGFILE} ${BKUP_DIR}/
  else
    truncate -s 0 ${LOGFILE}
  fi
fi

echo "Logging to ${LOGFILE} ..."
# Redirect stdout and stderr to LOGFILE and the terminal
exec > >(tee -a "${LOGFILE}") 2>&1

echo "Started running ${BEGIN_DATE}"

# Store the paths of the files in a dictionary so we know what files to move
# later for data processing
declare -A RUN_TO_PATH

# Move all the results into a directory tree friendlier for data processing
DEST_DIR=results/${BEGIN_DATE}
mkdir -p ${DEST_DIR}/cilk5

# Store files with details about the run alongside the results
cp ${CFG_PATH} ${DEST_DIR}/

P_COMPLETED=""

# Run all benchmarks for all desired core counts
for P in ${CORE_COUNTS}; do
  # If necessary, make a config file for the specified number of cores;
  # the config in CFG_NAME will be sourced as part of the generated config
  make_cfg ${CFG_PATH} ${P}

  ./run-cilk5-bench.sh --config-file ${P_CFG_NAME}
  CILK5_PATH=$(tail -1 last_successful_run.log)

  mv ${CILK5_PATH} ${DEST_DIR}/cilk5/${P}P

  cat last_successful_run.log >> ${DEST_DIR}/last_successful_run.log
  rm last_successful_run.log

  # Update the latest-results symlink to point to these results
  rm -f ${SCRIPT_DIR}/latest-results
  ln -rs ${DEST_DIR} ${SCRIPT_DIR}/latest-results
  
  if [ -n "${P_COMPLETED}" ]; then
    P_COMPLETED="${P_COMPLETED}, ${P}"
  else
    P_COMPLETED="${P}"
  fi

  # Generate a python file for data processing that specifies some details about
  # the machine data was collected on (e.g., core counts and cores per socket)
  ./gen-processing-cfg.sh --dest-dir "${SCRIPT_DIR}/latest-results" \
      --config ${CFG_PATH} --core-list "${P_COMPLETED}"

done

END_DATE=$(date +%Y-%m-%d-%H-%M-%S)
echo "Finished running ${END_DATE}"

# Store a copy of the logfile with the results
cp ${LOGFILE} ${DEST_DIR}

# Update the latest-complete symlink to point to this run
rm -f ${SCRIPT_DIR}/latest-complete
ln -rs ${DEST_DIR} ${SCRIPT_DIR}/latest-complete

# Cleanup the root directories data was stored in, provided they are now empty
for d in cilk5; do
  # Get the first regular file in d
  filename_if_any=$(find "${d}" -type f -print -quit)
  # If there was no file, we have the null string, so remove d
  if [ -z "${filename_if_any}" ]; then
    rm -r "${d}"
  fi
done

# Restore stdout and stderr
exec 1>&${orig_stdout}
exec 2>&${orig_stderr}

# Close the file descriptor copies
exec {orig_stdout}>&-
exec {orig_stderr}>&-

# Uncomment to bundle the results in a compressed tarball
#echo "Compressing to ${DEST_DIR}.tar.gz"
#tar -czf "${DEST_DIR}.tar.gz" "${DEST_DIR}"
#echo "Moving ${DEST_DIR}.tar.gz to ${DEST_DIR}"
#mv ${DEST_DIR}.tar.gz ${DEST_DIR}/

echo "${SCRIPT} finished"

${SCRIPT_DIR}/scripts/pushover/push.sh "${SCRIPT} done" "$(date)"
