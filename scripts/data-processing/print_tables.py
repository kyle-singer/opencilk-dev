#!/usr/bin/env python3

import os
import cilk5_parse as cilk5
import lib.parse_common as cmn
import sys

import numpy as np
import pandas as pd

from collections import defaultdict
from scipy import stats # type: ignore
from typing import DefaultDict, Optional

results_path_str='../../latest-complete/'
if len(sys.argv) > 1:
  results_path_str=sys.argv[1]
  if results_path_str[-1] != '/':
      results_path_str += '/'

drop_n = 0
if len(sys.argv) > 2:
    drop_n = int(sys.argv[2])
    drop_n = max(drop_n, 0)

drop_n_end = 0
if len(sys.argv) > 3:
    drop_n_end = int(sys.argv[3])

# Hack to be able to import bench_cfg
current_dir = os.path.dirname(os.path.abspath(__file__))
# os.path.join appropriately handles an absolute path as arg 2
results_dir = os.path.join(current_dir, results_path_str)

sys.path.append(results_dir)

from bench_cfg import *

vsn_sort = {
  "base-nosleep": 0,
  "nosleep": 1,
  "base-sleep": 2,
  "sleep": 3,
  "base-yield-nosleep": 4,
  "yield-nosleep": 5,
  "base-yield-sleep": 6,
  "yield-sleep": 7
}

base_vsn = "baseline-rts-nosleeping"


bench_sort = {
  # cilkbench
  "nqueens": 0,
  "ms-ss":1,
  "ms-sm": 2,
  "qsort": 4,
  "smm": 5,
  "lu": 6,
  "chol": 7,
  "ms": 8,
  "fib": 9,
}

vsn_dict = {
  "base-nosleep": "baseline-rts-nosleeping",
  "nosleep": "nonblocking-rts-nosleeping",
  "base-sleep": "baseline-rts-sleep",
  "sleep": "nonblocking-rts-sleep",
  "base-yield-nosleep": "baseline-rts-yield-nosleeping",
  "yield-nosleep": "nonblocking-rts-yield-nosleeping",
  "base-yield-sleep": "baseline-rts-yield-and-sleep",
  "yield-sleep": "nonblocking-rts-yield-and-sleep"
}

bench_dict = {
  # "dedup-reducer": "dedup",
}

def main(argv: list[str], argc: int) -> int:
  global base_vsn

  translated_rts_versions = [ vsn_dict.get(vsn, vsn) for vsn in rts_versions ]

  if base_vsn not in translated_rts_versions:
    base_vsn = translated_rts_versions[0]

  vsn_sort[base_vsn] = float('-inf')

  all_data: pd.DataFrame = pd.DataFrame()
  collected_energy : bool = True
  for p in sorted(core_counts):
    config_path: DefaultDict[str, Optional[str]] = defaultdict(lambda: None, {
      "cilk5": f"{results_path_str}cilk5/{p}P/",
    })

    data_table: pd.DataFrame = pd.DataFrame() #parse_all.parse_all(config_path)
    if len(cilk5_benches) and cilk5_benches != "":
        data_table = pd.concat([
            data_table,
            cmn.parse_all_benches(
                rts_versions, cilk5_benches, cilk5.parse_line,
                config_path["cilk5"], "cilk5.log", drop_n, drop_n_end
            )
        ])

    data_table = data_table.dropna(axis=1, how="all")
    if p % cores_per_socket == 0:
      socket_energy_list = [ f"cilk_energy{sock}" for sock in range(0, int(p / cores_per_socket)) ]
      collected_energy = collected_energy and all(col in data_table for col in socket_energy_list)

    data_table["P"] = p
    all_data = pd.concat([all_data, data_table])

  for col in all_data.columns:
    if col in ["vsn", "bench", "P"]:
      continue

    all_data[f"{col}_mad"] = all_data[col].apply(stats.median_abs_deviation)
    all_data[f"{col}_std"] = all_data[col].apply(np.std)
    all_data[f"{col}_avg"] = all_data[col].apply(np.mean)
    all_data[f"{col}_med"] = all_data[col].apply(np.median)
    all_data[f"{col}_mad_pct"] = 100 * (all_data[f"{col}_mad"] / all_data[f"{col}_med"])
    all_data[f"{col}_std_pct"] = 100 * (all_data[f"{col}_std"] / all_data[f"{col}_avg"])
    all_data = all_data.drop([col], axis=1, errors='raise')


  all_data["vsn_key"] = all_data["vsn"].map(lambda vsn: vsn_sort.get(vsn, 10000))
  all_data["bench_key"] = all_data["bench"].map(lambda bench: bench_sort.get(bench, float("inf")))
  all_data.sort_values(by=["bench_key", "P", "vsn_key"], ascending=[True, True, True], inplace=True)
  all_data.drop(["vsn_key", "bench_key"], axis=1, inplace=True)
  all_data.sort_index(inplace=True)
  #all_data.to_csv("results.csv")

  exec_thrd_latex_cols: list[str] = ["bench", "vsn"]
  exec_thrd_csv_cols: list[str] = ["bench", "vsn"]
  all_cores = []

  for p in all_data["P"].unique():
    all_cores += [p]
    exec_thrd_latex_cols += [f"\\hdr{{$T_{{{p}}}$}}"]
    exec_thrd_csv_cols += [f"T_{p}", f"{base_vsn}/T_{p}"]
  exec_thrd_latex_data: pd.DataFrame = pd.DataFrame(columns=exec_thrd_latex_cols, dtype=str)
  exec_thrd_csv_data: pd.DataFrame = pd.DataFrame(columns=exec_thrd_csv_cols, dtype=str)
  base_dict: dict[str, list[float]] = dict()
  for bench in all_data["bench"].unique():
    bench_data = all_data[all_data["bench"] == bench]
    bench = bench_dict.get(bench, bench)
    for vsn in bench_data["vsn"].unique():
      vsn_data = bench_data[bench_data["vsn"] == vsn]

      vsn = vsn_dict.get(vsn, vsn)

      latex_vsn_series: list[str] = [ bench, vsn ]
      csv_vsn_series: list[str] = [ bench, vsn ]
      for p in vsn_data["P"].unique():
        core_data = vsn_data[vsn_data["P"] == p]

        exec_t = core_data.loc[0, 'exec_avg']
        exec_fmt = ".16g"
        #exec_fmt = ".2f"
        #if (exec_t >= 100):
        #  exec_fmt = ".1f"
        #if (exec_t >= 1000):
        #  exec_fmt = ".0f"

        if vsn == base_vsn:
          if bench not in base_dict:
            base_dict[bench] = [0, 0]
          base_dict[bench] += [ exec_t ]
          latex_vsn_series += [ f"{exec_t:{exec_fmt}} \\emptyoh" ]
          csv_vsn_series += [ f"{exec_t:{exec_fmt}}", "-"]
        else:
          base_idx1 = len(latex_vsn_series)
          base_idx2 = len(latex_vsn_series) + 1
          latex_vsn_series += [
              f"{exec_t:{exec_fmt}} \\oh{{{base_dict[bench][base_idx1]/exec_t:{'.2f'}}}}"
          ]
          csv_vsn_series += [
              f"{exec_t:{exec_fmt}}", f"{base_dict[bench][base_idx1]/exec_t:{'.2f'}}"
          ]

      exec_thrd_latex_data = pd.concat([exec_thrd_latex_data, pd.Series(latex_vsn_series, index=exec_thrd_latex_data.columns).to_frame().T], ignore_index=True)
      exec_thrd_csv_data = pd.concat([exec_thrd_csv_data, pd.Series(csv_vsn_series, index=exec_thrd_csv_data.columns).to_frame().T], ignore_index=True)

  exec_thrd_latex_data = exec_thrd_latex_data.set_index(["bench", "vsn"])
  exec_thrd_csv_data = exec_thrd_csv_data.set_index(["bench", "vsn"])
  # The index MultiColumn (bench and vsn) are not part of "columns"
  column_format = "rr"
  for core in all_cores:
    column_format += "|r"
  # TODO: Why is this here? Does it do anything in the docker image?
  # exec_thrd_latex_data.style.multirow_align = 'c'
  with open("fig-time-thrd.tex", "w") as latex_out:
    latex_out.write("\\documentclass[10pt]{acmart}\n\n")
    latex_out.write("\\usepackage{multicol}\n")
    latex_out.write("\\usepackage{multirow}\n")
    latex_out.write("\\usepackage{xcolor}\n\n")
    latex_out.write("\\begin{document}\n\n")
    latex_out.write("\\begin{figure*}\n")
    latex_out.write("\\centering\n")
    latex_out.write("\\scriptsize\n")
    latex_out.write("\\newcommand{\\hdr}[1]{\\multicolumn{1}{c}{\\textit{#1}}}\n")
    latex_out.write("\\newcommand{\\oh}[1]{\\hspace{-1pt}\\scriptsize(\\textit{#1x})\\hspace{1pt}}\n")
    latex_out.write("\\newcommand{\\emptyoh}{\\textcolor{white}{\\hspace{-1pt}\\scriptsize{(\\textit{1.00x})}\\hspace{1pt}}}\n")
    exec_thrd_latex_data.style.to_latex(buf=latex_out, column_format=column_format, sparse_index=True, multirow_align='c', clines="skip-last;data")
    latex_out.write("\\vspace{-0.75em}\n\n")
    latex_out.write("\\caption{The average execution times, $T_p$, in\n")
    latex_out.write("seconds for the various systems running on $p$ cores.\n")
    latex_out.write("Values in parentheses are the ratio of the corresponding awake value to the\n")
    latex_out.write("left adjacent value (higher is better).}\n\n")
    latex_out.write("\\end{figure*}\n\n")
    latex_out.write("\\end{document}\n")
  exec_thrd_csv_data.to_csv("results.csv", mode="a")

  return 0

if __name__ == "__main__":
  main(sys.argv, len(sys.argv))
