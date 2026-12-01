#!/bin/bash
# Phase 3 queue, strictly sequential on GPU 7.
B=/data/melliott/moat-testing/round3; R=$B/r3run.sh; O=$B/p3/logs/phase3.out
for v in 7.2.1:7.2.1-complete 10.1.0:10.1.0-full 10.2.0:10.2.0-full; do t=${v%%:*}; img=rocm/dev-ubuntu-24.04:${v#*:}
  echo "=== RCCL fp8 probe $t" | tee -a $O; $R fp8-$t $img /work/p3/rccl/run-probe.sh $t 2>&1 | tee -a $O
  echo "=== all_reduce_bias $t" | tee -a $O; $R bias-$t $img /work/p3/run-bias.sh $t 2>&1 | tee -a $O
done
for v in 10.1.0 10.2.0; do echo "=== libhipcxx CAS, bundled hipccl $v" | tee -a $O
  $R cas-$v rocm/dev-ubuntu-24.04:$v-full bash -c 'H=$(ls -d /opt/rocm/include/hipccl); echo "hipccl: $H"; hipcc -std=c++20 --offload-arch=gfx942 -O2 -I $H -o /tmp/cas /work/p3/cas.hip && /tmp/cas' 2>&1 | tee -a $O; done
echo "=== C1 torch 2.14.1+rocm7.2 (wheel-bundled ROCr)" | tee -a $O; $R c1-t2141 moat-p3d-rocm721 /work/p3/c1/c1.sh /opt/venv/bin/python3 t2141-rocm72 yes 2>&1 | tee -a $O
echo "=== C1 torch 2.15.0+rocm10.0" | tee -a $O; $R c1-t2150 moat-p3d-rocm101 /work/p3/c1/c1.sh /opt/venv/bin/python3 t2150-rocm100 no 2>&1 | tee -a $O
for v in 10.2 10.1; do echo "=== C1 torch nightly rocm$v" | tee -a $O; $R c1-n$v rocm/dev-ubuntu-24.04:$v.0-full /work/p3/c1/c1.sh /work/p3/c1/venv-n$v/bin/python n-rocm$v no 2>&1 | tee -a $O; done
echo "=== PHASE3 DONE" | tee -a $O
