import re
import sys

import pandas as pd

from typing import Callable, Optional, TextIO

class DataArrays:
    exec_time: list[float]
    cilk_thread_time: list[float]
    pkg_energy: dict[int,list[float]]

    def __init__(self) -> None:
        self.exec_time = []
        self.cilk_thread_time = []
        self.pkg_energy = {}

# Logging functions
def line_values(arr: list[float]) -> str:
    std = stdev(arr)
    avg = median(arr)
    return f"{avg:.4f} ({std:.4f}, {std / avg * 100.0:.2f}%)"

def print_stats(prefix: str, data_arr: list[float], out: TextIO = sys.stdout) -> None:
    val_str = ""
    try:
        val_str = line_values(data_arr)
    except:
        val_str = f"NaN (NaN, NaN%)"

    print(f"{prefix}: {val_str}", file=out)
    print(f"#Raw {prefix}: {data_arr}", file=out)

def print_stats_line(prefix: str, data_arr: list[float], out: TextIO = sys.stdout) -> None:
    print_stats(prefix, data_arr, out)

#end Logging functions

def is_str_float(test: str) -> bool:
    is_float: bool = False
    val: float = -1.0
    try:
        val = float(test)
        is_float = True
    except:
        is_float = False

    return is_float

def clear_file(filename: Optional[str])-> None:
    if filename is None:
        return

    with open(filename, "w") as _:
        pass

def time_line_to_s(time_line: str) -> float:
    time_str: str = time_line.split('\t')[-1]
    time_split: list[str] = time_str[:-2].split('m')
    return float(time_split[0]) * 60 + float(time_split[1])

def scale_array(
        to_scale: list[float], scale_numer: list[float],
        scale_denom: list[float], denom_multiplier: float
    ) -> list[float]:

    scale_factor: list[float] = [
            scale_numer[i] / (scale_denom[i]*denom_multiplier)
            for i in range(0, len(scale_numer))
    ]

    return [ scale_factor[i] * to_scale[i] for i in range(0, len(to_scale)) ]

def parse_line_for_common_stats(line: str, data: DataArrays) -> None:
    if "Cilk User+Sys Time:" in line:
        data.cilk_thread_time.append(float(line.split(' ')[3]))
    elif "User+Sys Time:" in line:
        data.thread_time.append(float(line.split(' ')[2]))
    elif (match := re.search(r"package-(\d+)", line)):
        sock = match.group(1)
        val = float(line.split(' ')[1]) / 1e6
        val_list = data.pkg_energy.get(sock, [])
        val_list.append(val)
        data.pkg_energy[sock] = val_list

def parse_from_file(
        line_parser: Callable[[str, DataArrays], None], filename: str, vsn: str,
        bench: str, outlogfile: Optional[str] = None, skip_n: int = 0,
        skip_last_n: int = 0
    ) -> pd.DataFrame:

    d: DataArrays = DataArrays()

    logfile: TextIO
    with open(filename) as logfile:
        line: str
        for line in logfile:
            line_parser(line, d)


    if outlogfile is not None:
        with open(outlogfile, "a") as out:
            print(f"--{filename.split('/')[-1]}--", file=out)
            print_stats("Avg exec (bench)", d.exec_time, out)
            print_stats("Thread (cilkified regions)", d.cilk_thread_time, out)
            for sock,vals in d.pkg_energy.items():
              print_stats(f"Cilkified Pkg{sock} Energy (Joules)", vals, out)


    end_idx = len(d.exec_time) - skip_last_n if skip_last_n >= 0 else -skip_last_n
    
    all_but_energy = {
        "vsn": [vsn], "bench": [bench], "exec": [d.exec_time[skip_n:end_idx]],
        "cilk_thread":
          [d.cilk_thread_time[skip_n:end_idx]] if d.cilk_thread_time else None,
    }

    energy = { f"cilk_energy{sock}": [vals[skip_n:end_idx]] for sock,vals in d.pkg_energy.items() }

    return pd.DataFrame({ **all_but_energy, **energy })

def parse_all_benches(
        vsns: list[str], benches: list[str],
        line_parser: Callable[[str, DataArrays], None],
        path: Optional[str] = None,
        outlogfile: Optional[str] = None, skip_n: int = 0,
        skip_last_n: int = 0
    ) -> pd.DataFrame:

    path = path if path else "./"
    if path[-1] != '/':
        path += '/'

    clear_file(outlogfile)

    data_table: pd.DataFrame = pd.DataFrame()
    for bench in benches:
        for vsn in vsns:
            filename: str = f"{path}{vsn}-{bench}.log"
            frame: pd.DataFrame = pd.DataFrame()
            data_table = pd.concat([
                data_table,
                parse_from_file(
                    line_parser=line_parser, filename=filename, vsn=vsn,
                    bench=bench, outlogfile=outlogfile, skip_n=skip_n,
                    skip_last_n=skip_last_n
                )
            ])

    return data_table
