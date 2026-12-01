#!/bin/bash
# In-container: build the probe and run each case in its own process.
cd /work/p3/rccl; T=$1; export HOME=/tmp
hipcc --offload-arch=gfx942 -O1 -o fp8_probe-$T fp8_probe.cpp -I/opt/rocm/include -L/opt/rocm/lib -lrccl -Wl,-rpath,/opt/rocm/lib 2>&1 | grep -v warning | head -5
ls /opt/rocm/lib/librccl.so* | head -2
for d in e4m3 e5m2; do for o in sum avg premulsum; do
  out=$(timeout 120 ./fp8_probe-$T $d $o 2>&1); rc=$?
  echo "CASE $d $o rc=$rc :: $(echo "$out" | grep -E 'PASS|FAIL|Cannot find|rccl ' | tr '\n' ' ' | cut -c1-300)"
done; done
