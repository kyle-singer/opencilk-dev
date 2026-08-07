#!/usr/bin/env bash

set -e
set -u
set -o pipefail

./scripts/quiesce/turnoff_numa_balancing.sh

./scripts/quiesce/turnoff_ht.sh

./scripts/quiesce/turnoff_boost.sh

./scripts/quiesce/set_perf_governor.sh
