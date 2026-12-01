#!/bin/bash
cd /work/p3/rccl; T=$1; export HOME=/tmp
hipcc --offload-arch=gfx942 -O1 -o bias_probe-$T bias_probe.cpp -lrccl -L/opt/rocm/lib -Wl,-rpath,/opt/rocm/lib 2>&1 | grep -iv warning | head -3
./bias_probe-$T
