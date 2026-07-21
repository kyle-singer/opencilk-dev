/*
 * Copyright (c) 1994-2003 Massachusetts Institute of Technology
 * Copyright (c) 2003 Bradley C. Kuszmaul
 * Copyright (c) 2013 I-Ting Angelina Lee and Tao B. Schardl 
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307  USA
 *
 */

#include <cilk/cilk.h>
#include <cilk/cilkscale.h>
#include <stdlib.h>
#include <stdio.h>
#include <time.h>

unsigned long long todval (struct timespec *tp) {
    return tp->tv_sec * 1000 * 1000 * 1000 + tp->tv_nsec;
}

#ifdef SERIAL
#include <cilk/cilk_stub.h>
#endif

int fib(int n) {
    if (n < 2) { 
        return (n);

    } else {
        /* int x = 0; */
        /* int y = 0; */
        int x, y;
        x = cilk_spawn fib(n - 1);
        y = fib(n - 2);
        cilk_sync;

        return (x + y);
    }
}

int main(int argc, char *argv[]) {

    int n, runs = 1, warm = 0, result;

    if (argc < 2 || argc > 4) {
        fprintf(stderr, "Usage: fib [<cilk options>] <n> [<runs> <warm>]\n");
        exit(1); 
    }

    if (argc > 2) {
        runs = atoi(argv[2]);
    }

    if (argc > 3) {
        warm = atoi(argv[3]);
    }

    n = atoi(argv[1]);

    struct timespec t1, t2;
    for (int i = 0; i < runs + warm; ++i) {
        clock_gettime(CLOCK_MONOTONIC_RAW, &t1);
        wsp_t start = wsp_getworkspan();
        result = fib(n);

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

    fprintf(stdout, "Result: %d\n", result);
    return 0;
}
