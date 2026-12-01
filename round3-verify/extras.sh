#!/bin/bash
B=/data/melliott/moat-testing/round3; R=$B/r3run.sh; O=$B/p3/logs/extras.out
while pgrep -f 'p2/bisect.sh' >/dev/null || pgrep -f 'round3/chain.sh' >/dev/null || docker ps --format '{{.Names}}' | grep -q '^r3-'; do sleep 30; done
for v in 7.2.1:7.2.1-complete 10.1.0:10.1.0-full 10.2.0:10.2.0-full; do t=${v%%:*}; img=rocm/dev-ubuntu-24.04:${v#*:}
  echo "=== bias probe $t" | tee -a $O; $R biasprobe-$t $img /work/p3/rccl/run-bias-probe.sh $t 2>&1 | tee -a $O; done
echo "=== fp8 premulsum (fp8 scalar) 7.2.1" | tee -a $O; $R fp8b-7.2.1 rocm/dev-ubuntu-24.04:7.2.1-complete /work/p3/rccl/run-probe2.sh 7.2.1 2>&1 | tee -a $O
echo "=== C1 gdb x4 (torch 2.14.1+rocm7.2)" | tee -a $O; $R c1-gdb4 moat-p3d-rocm721 /work/p3/c1/gdb4.sh 2>&1 | tee -a $O
echo "=== EXTRAS DONE" | tee -a $O
