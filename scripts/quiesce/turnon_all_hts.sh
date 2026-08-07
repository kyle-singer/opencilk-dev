#!/usr/bin/env bash

for cpunum in $(seq 0 1 79);
do
	echo 1 > /sys/devices/system/cpu/cpu$cpunum/online
done
