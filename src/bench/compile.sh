#!/bin/bash

READLINK=readlink

# Get the absolute path to this file
SCRIPT=$($READLINK -f "$0")

# Get the absolute path to the directory this file is in
SCRIPTPATH=$(dirname "$SCRIPT")

cd ${SCRIPTPATH}

SCRIPT_PARENT=$(dirname "${SCRIPTPATH}")

set -e

HAS_NO_ARGS=1
BUILD_CILKBENCH=0
BUILD_CILK5=0

NPROCS=$(nproc)

ROOT_DIR=$(dirname "${SCRIPT_PARENT}")
: ${CILK_BUILD_DIR:=build}
BUILD_DIR=${ROOT_DIR}/${CILK_BUILD_DIR}
SRC_DIR=${ROOT_DIR}/src
CHEETAH_ROOT="${BUILD_DIR}/cheetah"
COMPILER_DIR=${ROOT_DIR}/build/opencilk/bin
: ${CILKSCALE:=""}
: ${COMMON_FLAGS:=""}
: ${COMMON_LDFLAGS:=""}

export CC="${COMPILER_DIR}/clang"
export CXX="${COMPILER_DIR}/clang++"

declare -A PREFIX_TO_RSRC_DIR
PREFIX_TO_RSRC_DIR[sleep]=sleep-build
PREFIX_TO_RSRC_DIR[nosleep]=no-sleep-build
PREFIX_TO_RSRC_DIR[base-sleep]=base-sleep-build
PREFIX_TO_RSRC_DIR[base-nosleep]=base-no-sleep-build
PREFIX_TO_RSRC_DIR[yield-sleep]=yield-sleep-build
PREFIX_TO_RSRC_DIR[yield-nosleep]=yield-no-sleep-build
PREFIX_TO_RSRC_DIR[base-yield-sleep]=base-yield-sleep-build
PREFIX_TO_RSRC_DIR[base-yield-nosleep]=base-yield-no-sleep-build

declare -A PREFIX_TO_FLAGS
PREFIX_TO_FLAGS[sleep]="-DVANILLA_THIEF_SLEEP=1 ${CILKSCALE} -mcx16"
PREFIX_TO_FLAGS[nosleep]="-DENABLE_THIEF_SLEEP=0 ${CILKSCALE} -mcx16"
PREFIX_TO_FLAGS[base-sleep]="-DVANILLA_THIEF_SLEEP=1 ${CILKSCALE} -mcx16"
PREFIX_TO_FLAGS[base-nosleep]="-DENABLE_THIEF_SLEEP=0 ${CILKSCALE} -mcx16"
PREFIX_TO_FLAGS[yield-sleep]="-DVANILLA_THIEF_SLEEP=1 ${CILKSCALE} -mcx16"
PREFIX_TO_FLAGS[yield-nosleep]="-DENABLE_THIEF_SLEEP=0 ${CILKSCALE} -mcx16"
PREFIX_TO_FLAGS[base-yield-sleep]="-DVANILLA_THIEF_SLEEP=1 ${CILKSCALE} -mcx16"
PREFIX_TO_FLAGS[base-yield-nosleep]="-DENABLE_THIEF_SLEEP=0 ${CILKSCALE} -mcx16"

VERSIONS="${!PREFIX_TO_RSRC_DIR[@]}"
if [[ $# -gt 0 ]]; then
    HAS_NO_ARGS=0
fi

POSITIONAL_ARGS=()

while [[ $# -gt 0 ]]; do
  case $1 in
    --cilkbench)
      BUILD_CILKBENCH=1
      shift # past argument
      ;;
    --cilk5)
      BUILD_CILK5=1
      shift # past argument
      ;;
    --versions)
        shift # past argument
        VERSIONS="${1}"
        shift # past argument
        ;;
    *)
      echo "Unknown option $1"
      exit 1
      ;;
  esac
done

if [ ${HAS_NO_ARGS} -eq 1 ]; then
    BUILD_CILKBENCH=1
fi

if [ ${BUILD_CILKBENCH} -eq 1 ]; then
    pushd cilkbench/reducers/dedup/src/cilk/
      
      for prefix in ${VERSIONS}; do
        OUT_DIR=${BUILD_DIR}/cilkbench/reducers/dedup/${prefix}
        rm -rf ${OUT_DIR}
        mkdir -p ${OUT_DIR}
        CILKFLAG="-O3 ${COMMON_FLAGS} -fopencilk --opencilk-resource-dir=${CHEETAH_ROOT}/${PREFIX_TO_RSRC_DIR[${prefix}]} ${PREFIX_TO_FLAGS[${prefix}]} ${CILKSCALE}" EXTRA_LDFLAGS="${CILKSCALE} ${COMMON_LDFLAGS}" make -B
        mv dedup-reducer ${OUT_DIR}/
      
      done
    
    popd # reducers/dedup/src/cilk/
fi
    
if [ ${BUILD_CILKBENCH} -eq 1 ]; then
    BUILD_CILK5=1
fi
    
if [ ${BUILD_CILK5} -eq 1 ]; then
    pushd cilkbench/cilk5
      TARGETS="$(make print-targets)"
      for prefix in ${VERSIONS}; do

        OUT_DIR=${BUILD_DIR}/cilkbench/cilk5/${prefix}
        OUT_OBJS_DIR=${OUT_DIR}/objs
        rm -rf ${OUT_DIR}
        mkdir -p ${OUT_DIR}
        mkdir -p ${OUT_OBJS_DIR}

        CILKFLAG="-O3 ${COMMON_FLAGS} -fopencilk --opencilk-resource-dir=${CHEETAH_ROOT}/${PREFIX_TO_RSRC_DIR[${prefix}]} ${PREFIX_TO_FLAGS[${prefix}]} ${CILKSCALE}" make clean
        set -x
        CILKFLAG="-O3 ${COMMON_FLAGS} -fopencilk --opencilk-resource-dir=${CHEETAH_ROOT}/${PREFIX_TO_RSRC_DIR[${prefix}]} ${PREFIX_TO_FLAGS[${prefix}]} ${CILKSCALE}" EXTRA_LDLIBS="${CILKSCALE} ${COMMON_LDFLAGS}" make -B
    
        mv *.o ${OUT_OBJS_DIR}
        for target in ${TARGETS}; do
            mv ${target} ${OUT_DIR}/
        done

        set +x
      done
    
    popd # cilkbench/cilk5
fi
