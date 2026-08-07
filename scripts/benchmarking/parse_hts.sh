#!/usr/bin/env bash

set -e
set -u
set -o pipefail

# Get the logical cpu, physical cpu, and NUMA node as a csv;
# cut out (grep -v) the header (lines starting with #)
USABLE_CORES="$(lscpu --parse=cpu,core,socket | grep -v '^#')"
# sort lines by the socket id (3rd field to 3rd field),
# then by logical cpu id (1st field to 1st field)
USABLE_CORES="$(sort -t',' -k3n,3n -k1n,1n <<< ${USABLE_CORES})"
# Remove duplicate physical core ids, keeping the lower logical id
USABLE_CORES="$(awk -F, '!seen[$2]++' <<< ${USABLE_CORES})"

# The number of cores per socket is assumed to be the same for all sockets;
# count the number of cores on socket id 0 (the number of lines where the 3rd
# csv value from lscpu, the socket id, is 0)
CORES_PER_SOCKET=$(awk -F',' '$3 == 0' <<< ${USABLE_CORES} | wc -l)

# What's left in USABLE_CORES are the cores we want to use; extract the logical
# core ids into an array.
USABLE_CORES=($(cut -d',' -f1 <<< ${USABLE_CORES}))

# The number of physical cores we can use is equal to the length of the
# USABLE_CORES array.
NCORES=${#USABLE_CORES[@]}
