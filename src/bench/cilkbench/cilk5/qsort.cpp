// -*- C++ -*-

/*
 * qsort.cpp
 *
 * An implementation of quicksort using Intel(R) Cilk(TM) Plus parallelization.
 *
 * Copyright (C) 2009-2010 Intel Corporation. All Rights Reserved.
 *
 * The source code contained or described herein and all
 * documents related to the source code ("Material") are owned by 
 * Intel Corporation or its suppliers or licensors. Title to the
 * Material remains with Intel Corporation or its suppliers and
 * licensors. The Material is protected by worldwide copyright
 * laws and treaty provisions.  No part of the Material may be
 * used, copied, reproduced, modified, published, uploaded,
 * posted, transmitted, distributed,  or disclosed in any way
 * except as expressly provided in the license provided with the
 * Materials.  No license under any patent, copyright, trade
 * secret or other intellectual property right is granted to or
 * conferred upon you by disclosure or delivery of the Materials,
 * either expressly, by implication, inducement, estoppel or
 * otherwise, except as expressly provided in the license
 * provided with the Materials. 
 */

#include <cilk/cilk.h>
#include <cilk/cilkscale.h>
#include <algorithm>
#include <iostream>
#include <iterator>
#include <functional>
#include <sys/time.h>

#if CILKSAN
#include "cilksan.h"
#endif

#ifdef SERIAL
#include <cilk/cilk_stub.h>
#endif

// Sort the range between bidirectional iterators begin and end.
// end is one past the final element in the range.
// Use the Quick Sort algorithm, using recursive divide and conquer.
// This function is NOT the same as the Standard C Library qsort() function.
// This implementation is pure C++ code before Intel(R) Cilk(TM) Plus 
// conversion.
void sample_qsort(int * begin, int * end) {
  if (begin != end) {
    --end;  // Exclude last element (pivot) from partition
    int * middle = std::partition(begin, end,
        std::bind2nd(std::less<int>(), *end));
    using std::swap;
    swap(*end, *middle);    // move pivot to middle

    cilk_spawn sample_qsort(begin, middle);
    sample_qsort(++middle, ++end); // Exclude pivot and restore end
    cilk_sync;
  }
}

unsigned long long todval (struct timespec *tp) {
    return tp->tv_sec * 1000 * 1000 * 1000 + tp->tv_nsec;
}

// A simple test harness 
int qmain(int n, bool check, int nruns, int warm) {

  int* a = new int[n];
  int* a_orig = new int[n];

  for (int i = 0; i < n; ++i)
    a_orig[i] = i;

  srand(42);
  std::random_shuffle(a_orig, a_orig + n, [](int mod) -> int { return std::rand() % mod; });

  //cilk_scope {
    std::cout << "Sorting " << n << " integers" << std::endl;
  //}

  struct timespec t1, t2;
  wsp_t start, end;
  for (int i = 0; i < nruns + warm; ++i) {
    std::copy_n(a_orig, n, a);
    std::cout << "Sorting start\n";
    start = wsp_getworkspan();
    cilk_scope {
        clock_gettime(CLOCK_MONOTONIC_RAW, &t1);
        sample_qsort(a, a + n);
        clock_gettime(CLOCK_MONOTONIC_RAW, &t2);
    }
    end = wsp_getworkspan();
    wsp_t elapsed = wsp_sub(end, start);
    unsigned long long runtime_ns = todval(&t2)-todval(&t1);
    if (i >= warm) {
        printf("RUN_%d\n", i - warm);
        wsp_dump(elapsed, "cilk-region");
        std::cout << runtime_ns/1e9 << "\n";
    }
  }

  if (check) {
    // Confirm that a is sorted and that each element contains the index.
    for (int i = 0; i < n - 1; ++i) {
      if (a[i] >= a[i + 1] || a[i] != i) {
        std::cerr << "Sort failed at location i=" << i << " a[i] = "
          << a[i] << " a[i+1] = " << a[i + 1] << std::endl;
        delete[] a;
        return 1;
      }
    }

    std::cerr << "Sort succeeded." << std::endl;
  }

  delete[] a;
  return 0;
}

int main(int argc, char* argv[]) {

  int n = 10 * 1000 * 1000;
  int nruns = 1, warm = 0;
  bool check = true;
  if (argc > 1) {
    n = std::atoi(argv[1]);
    if (n <= 0) {
      std::cerr << "Invalid argument" << std::endl;
      std::cerr << "Usage: qsort N" << std::endl;
      std::cerr << "       N = number of elements to sort" << std::endl;
      return 1;
    }
  }

  if (argc > 2) {
    check = std::atoi(argv[2]) > 0;
  }

  if (argc > 3) {
    nruns = std::atoi(argv[3]);
  }

  if (argc > 4) {
    warm = std::atoi(argv[4]);
  }

  int ret = qmain(n, check, nruns, warm);

  return ret;
}
