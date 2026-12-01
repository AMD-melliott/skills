#!/bin/bash
# In-container: build unmodified rccl-tests (rocm-systems 45dfe66ff0) and run all_reduce_bias_perf on 1 rank.
T=$1; export HOME=/tmp; cd /work/p3; rm -rf bt-$T; cp -a rccl-tests bt-$T; cd bt-$T
export LD_LIBRARY_PATH=/opt/rocm/lib:${LD_LIBRARY_PATH:-}
make -j32 GPU_TARGETS=gfx942 NCCL_HOME=/opt/rocm > /work/p3/logs/bias-build-$T.log 2>&1; echo "build rc=$?"
ls build/*_perf >/dev/null 2>&1 || { tail -15 /work/p3/logs/bias-build-$T.log; exit 1; }
out=$(./build/all_reduce_bias_perf -b 8 -e 64M -f 4 -c 1 -o all -d all 2>&1); rc=$?
echo "$out" > /work/p3/logs/bias-all-$T.log
echo "ALL dtypes/ops rc=$rc  oob-ok-lines=$(echo "$out" | grep -c 'Out of bounds values : 0 OK')"
for d in int8 uint8 int32 uint32 int64 uint64 half float double bfloat16 fp8_e4m3 fp8_e5m2; do for o in sum prod max min avg mulsum; do
  out=$(timeout 300 ./build/all_reduce_bias_perf -b 8 -e 1M -f 4 -c 1 -o $o -d $d 2>&1); rc=$?
  w=$(echo "$out" | awk '$1 ~ /^[0-9]+$/ && NF>=10 {s+=$9+$NF} END{print s+0}')
  if [ $rc -ne 0 ] || ! echo "$out" | grep -q 'Out of bounds values : 0 OK'; then echo "BAD $d $o rc=$rc :: $(echo "$out" | grep -iE 'error|abort|cannot|wrong|fail|invalid' | head -3 | tr '\n' ' ' | cut -c1-300)"; fi
done; done; echo "per-case sweep done"
