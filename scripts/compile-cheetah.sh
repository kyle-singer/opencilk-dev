#!/bin/bash

READLINK=readlink

# Get the absolute path to this file
SCRIPT=$($READLINK -f "$0")

# Get the absolute path to the directory this file is in
SCRIPT_PATH=$(realpath $(dirname "${SCRIPT}"))

PROJ_ROOT=$(dirname "${SCRIPT_PATH}")
NB_CHEETAH_ROOT=${PROJ_ROOT}/src/cheetah
BASE_CHEETAH_ROOT=${PROJ_ROOT}/src/baseline-cheetah

set -x
set -e


LLVM_PATH="${PROJ_ROOT}/build/opencilk/bin"
C_COMPILER="${LLVM_PATH}/clang"
CXX_COMPILER="${LLVM_PATH}/clang++"
LLVM_CONFIG="${LLVM_PATH}/llvm-config"

BUILD_DIR_PATH="${PROJ_ROOT}/build/cheetah"
HANDCOMP_BUILD_DIR_PATH="${PROJ_ROOT}/build/handcomp_test"

HANDCOMP_BENCHES="fib mm_dac nqueens cilksort"
COMMON_CFLAGS="-Wall -O3"
COMMON_RUNTIME_CFLAGS="${COMMON_CFLAGS} -D_DEBUG -D__STDC_CONSTANT_MACROS -D__STDC_FORMAT_MACROS -D__STDC_LIMIT_MACROS -fno-semantic-interposition -Werror=date-time -Werror=unguarded-availability-new -Wextra -Wno-unused-parameter -Wwrite-strings -Wmissing-field-initializers -Wimplicit-fallthrough -Wcovered-switch-default -Wno-comment -Wstring-conversion -Wmisleading-indentation -Wctad-maybe-unsupported -ffunction-sections -fdata-sections -DNDEBUG -fPIC -mcx16"

CMAKE_ARGS="-DCMAKE_C_COMPILER=${C_COMPILER} -DCMAKE_CXX_COMPILER=${CXX_COMPILER} -DLLVM_CONFIG_PATH=${LLVM_CONFIG} -DCMAKE_EXPORT_COMPILE_COMMANDS=On"

declare -A NB_PREFIX_TO_RSRC_DIR
NB_PREFIX_TO_RSRC_DIR[vanilla-sleep]=sleep-build
NB_PREFIX_TO_RSRC_DIR[vanilla]=no-sleep-build
NB_PREFIX_TO_RSRC_DIR[yield-vanilla]=yield-no-sleep-build
NB_PREFIX_TO_RSRC_DIR[yield-vanilla-sleep]=yield-sleep-build

declare -A NB_PREFIX_TO_FLAGS
NB_PREFIX_TO_FLAGS[vanilla-sleep]="-DSCHED_YIELD_BETWIXT_STEALS=0 -DENABLE_THIEF_SLEEP=1 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"
NB_PREFIX_TO_FLAGS[vanilla]="-DSCHED_YIELD_BETWXIT_STEALS=0 -DENABLE_THIEF_SLEEP=0 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"
NB_PREFIX_TO_FLAGS[yield-vanilla-sleep]="-DSCHED_YIELD_BETWIXT_STEALS=1 -DENABLE_THIEF_SLEEP=1 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"
NB_PREFIX_TO_FLAGS[yield-vanilla]="-DSCHED_YIELD_BETWIXT_STEALS=1 -DENABLE_THIEF_SLEEP=0 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"

rm -rf ${BUILD_DIR_PATH}
rm -rf ${HANDCOMP_BUILD_DIR_PATH}

mkdir ${BUILD_DIR_PATH}
mkdir ${HANDCOMP_BUILD_DIR_PATH}

for prefix in "${!NB_PREFIX_TO_RSRC_DIR[@]}"; do
    cd "${NB_CHEETAH_ROOT}"

    CURR_BUILD_DIR="${BUILD_DIR_PATH}/${NB_PREFIX_TO_RSRC_DIR[${prefix}]}"
    mkdir -p "${CURR_BUILD_DIR}"
    CURR_HANDCOMP_BUILD_DIR="${HANDCOMP_BUILD_DIR_PATH}/${NB_PREFIX_TO_RSRC_DIR[${prefix}]}"
    mkdir -p "${CURR_HANDCOMP_BUILD_DIR}"

    cd "${CURR_BUILD_DIR}"

        CFLAGS="${PREFIX_TO_FLAGS[${prefix}]}" cmake ${CMAKE_ARGS} ${NB_CHEETAH_ROOT}
        cmake --build . -- VERBOSE=1 -j

    cd "${NB_CHEETAH_ROOT}"

    cd handcomp_test

    make -B RESOURCE_DIR="${CURR_BUILD_DIR}"
    for bench in ${HANDCOMP_BENCHES}; do
        mv ${bench} "${CURR_HANDCOMP_BUILD_DIR}/${bench}"
    done
done

declare -A BASE_PREFIX_TO_RSRC_DIR
BASE_PREFIX_TO_RSRC_DIR[base-vanilla-sleep]=base-sleep-build
BASE_PREFIX_TO_RSRC_DIR[base-vanilla]=base-no-sleep-build
BASE_PREFIX_TO_RSRC_DIR[base-yield-vanilla-sleep]=base-yield-sleep-build
BASE_PREFIX_TO_RSRC_DIR[base-yield-vanilla]=base-yield-no-sleep-build

declare -A BASE_PREFIX_TO_FLAGS
BASE_PREFIX_TO_FLAGS[base-vanilla-sleep]="-DSCHED_YIELD_BETWIXT_STEALS=0 -DENABLE_THIEF_SLEEP=1 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"
BASE_PREFIX_TO_FLAGS[base-vanilla]="-DSCHED_YIELD_BETWIXT_STEALS=0 -DENABLE_THIEF_SLEEP=0 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"
BASE_PREFIX_TO_FLAGS[base-yield-vanilla-sleep]="-DSCHED_YIELD_BETWIXT_STEALS=1 -DENABLE_THIEF_SLEEP=1 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"
BASE_PREFIX_TO_FLAGS[base-yield-vanilla]="-DSCHED_YIELD_BETWIXT_STEALS=1 -DENABLE_THIEF_SLEEP=0 -DENABLE_WORKER_PINNING=0 ${COMMON_RUNTIME_CFLAGS}"

for prefix in "${!BASE_PREFIX_TO_RSRC_DIR[@]}"; do
    cd "${BASE_CHEETAH_ROOT}"

    CURR_BUILD_DIR="${BUILD_DIR_PATH}/${BASE_PREFIX_TO_RSRC_DIR[${prefix}]}"
    mkdir -p "${CURR_BUILD_DIR}"
    CURR_HANDCOMP_BUILD_DIR="${HANDCOMP_BUILD_DIR_PATH}/${BASE_PREFIX_TO_RSRC_DIR[${prefix}]}"
    mkdir -p "${CURR_HANDCOMP_BUILD_DIR}"

    cd "${CURR_BUILD_DIR}"

        CFLAGS="${PREFIX_TO_FLAGS[${prefix}]}" cmake ${CMAKE_ARGS} ${BASE_CHEETAH_ROOT}
        cmake --build . -- VERBOSE=1 -j

    cd "${BASE_CHEETAH_ROOT}"

    cd handcomp_test

    make -B RESOURCE_DIR="${CURR_BUILD_DIR}"
    for bench in ${HANDCOMP_BENCHES}; do
        mv ${bench} "${CURR_HANDCOMP_BUILD_DIR}/${bench}"
    done
done
