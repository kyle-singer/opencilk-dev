#!/usr/bin/env python3

import re
import sys

import pandas as pd

from lib.parse_common import *

from typing import Callable, Optional

BENCHES: list[str] = [
    "chol", "ms", "qsort", "ms-sm", "fib",
    "ms-ss", "lu", "smm"
]

VERSIONS: list[str] = [
    "awake", "nap", "sleep", "parlay-sleep", "wombat"
]

def parse_line(line: str, data: DataArrays) -> None:
    val: float

    if is_str_float(line):
        val = float(line)
        data.exec_time.append(val)
    else:
        parse_line_for_common_stats(line, data)

def main(argv: list[str], argc: int) -> int:
    print(f"BENCHES={BENCHES}")
    print(f"VERSIONS={VERSIONS}")

    print(f"{argc} args")
    print(f"args: {argv}")
    data_table: pd.DataFrame = parse_all_benches(
            VERSIONS, BENCHES, parse_line, "cilk5.log"
    )
    data_table = data_table.dropna(axis=1, how="all")
    print(f"{data_table}")

    return 0

if __name__ == "__main__":
    main(sys.argv, len(sys.argv))
