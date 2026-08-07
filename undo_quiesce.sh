#!/usr/bin/env bash

set -e
set -u
set -o pipefail

./scripts/quiesce/undo_set_perf_governor.sh

./scripts/quiesce/undo_turnoff_boost.sh

./scripts/quiesce/undo_turnoff_ht.sh

./scripts/quiesce/undo_turnoff_numa_balancing.sh
