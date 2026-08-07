#!/usr/bin/env python3

import sys

import cilk5_parse as cilk5
import pandas as pd

import lib.parse_common as cmn

from collections import defaultdict
from typing import DefaultDict, Optional

all_data: pd.DataFrame = pd.DataFrame()

def parse_all(config_path: DefaultDict[str, Optional[str]]) -> pd.DataFrame:
    return pd.concat([
            cmn.parse_all_benches(
                cilk5.VERSIONS, cilk5.BENCHES, cilk5.parse_line,
                config_path["cilk5"], "cilk5.log"
            )
    ])


def main(argv: list[str], argc: int) -> int:
    global all_data
    for p in [ 1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31, 33, 35, 37, 39 ]:
        config_path: DefaultDict[str, Optional[str]] = defaultdict(lambda: None, {
            "cilk5": f"../latest-results/cilk5/{p}P/",
        })
        data_table: pd.DataFrame = parse_all(config_path)
        data_table = data_table.dropna(axis=1, how="all")
        data_table["P"] = p
        all_data = pd.concat([all_data, data_table])
        print(f"{data_table}")

    return 0

if __name__ == "__main__":
    main(sys.argv, len(sys.argv))
