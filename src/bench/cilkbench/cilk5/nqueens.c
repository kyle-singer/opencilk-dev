#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <stdint.h>

#include <cilk/cilk.h>
#include <cilk/cilkscale.h>

#if CILKSAN
#include "cilksan.h"
#endif

#ifdef SERIAL
#include <cilk/cilk_stub.h>
#endif

unsigned long long todval (struct timespec *tp) {
    return tp->tv_sec * 1000 * 1000 * 1000 + tp->tv_nsec;
}

// int * count;

/* 
 * nqueen  4 = 2 
 * nqueen  5 = 10 
 * nqueen  6 = 4 
 * nqueen  7 = 40 
 * nqueen  8 = 92 
 * nqueen  9 = 352 
 * nqueen 10 = 724
 * nqueen 11 = 2680 
 * nqueen 12 = 14200 
 * nqueen 13 = 73712 
 * nqueen 14 = 365596 
 * nqueen 15 = 2279184 
 */

/*
 * <a> contains array of <n> queen positions.  Returns 1
 * if none of the queens conflict, and returns 0 otherwise.
 */
int ok (int n, char *a) {

  int i, j;
  char p, q;

  for (i = 0; i < n; i++) {
    p = a[i];
    for (j = i + 1; j < n; j++) {
      q = a[j];
      if (q == p || q == p - (j - i) || q == p + (j - i))
        return 0;
    }
  }

  return 1;
}

int nqueens (int n, int j, char *a) {

  char *b;
  int i;
  int *count;
  int solNum = 0;

  if (n == j) {
    return 1;
  }

  count = (int *) alloca(n * sizeof(int));
  (void) memset(count, 0, n * sizeof (int));

  for (i = 0; i < n; i++) {

    /***
     * ANGE: strictly speaking, this (alloca after spawn) is frowned 
     * up on, but in this case, this is ok, because b returned by 
     * alloca is only used in this iteration; later spawns don't 
     * need to be able to access copies of b from previous iterations 
     ***/
    /* b = (char *) alloca((j + 1) * sizeof (char)); */
    char *b_alloc = (char *) alloca((j + 1) * sizeof (char) + 31);
    b = (char*)(((uintptr_t)b_alloc + 31) & ~31);
    memcpy(b, a, j * sizeof (char));
    b[j] = i;

    if(ok (j + 1, b)) {
      count[i] = cilk_spawn nqueens(n, j + 1, b);
    }
  }
  cilk_sync;

  // #pragma clang loop vectorize(disable)
  for(i = 0; i < n; i++) {
    solNum += count[i];
  }

  return solNum;
}


int main(int argc, char *argv[]) { 

  int n = 13;
  char *a;
  int res;
  int nruns = 1, warm = 0;

  if (argc < 2) {
    fprintf (stderr, "Usage: %s [<cilk-options>] <n>\n", argv[0]);
    fprintf (stderr, "Use default board size, n = 13.\n");

  } else {
    n = atoi (argv[1]);
    fprintf (stdout, "Running %s with n = %d.\n", argv[0], n);
  }

  if (argc > 2) {
    nruns = atoi(argv[2]);
  }

  if (argc > 3) {
    warm = atoi(argv[3]);
  }

  a = (char *) alloca (n * sizeof (char));
  res = 0;

  struct timespec t1, t2;
  for (int i = 0; i < nruns + warm; ++i) {
    clock_gettime(CLOCK_MONOTONIC_RAW, &t1);
    wsp_t start = wsp_getworkspan();

    res = nqueens(n, 0, a);

    wsp_t end = wsp_getworkspan();
    clock_gettime(CLOCK_MONOTONIC_RAW, &t2);
    wsp_t elapsed = wsp_sub(end, start);
    unsigned long long runtime_ns = (todval(&t2)-todval(&t1));
    if (i >= warm) {
        printf("RUN_%d\n", i - warm);
        wsp_dump(elapsed, "cilk-region");
        printf("%f\n", runtime_ns/1e9);
    }
  }

  if (res == 0) {
    fprintf (stdout, "No solution found.\n");
  } else {
    fprintf (stdout, "Total number of solutions : %d\n", res);
  }

  return 0;
}
