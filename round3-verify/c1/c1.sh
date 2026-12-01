#!/bin/bash
# In-container C1 matrix. args: <python> <tag> <pytest:yes|no>
PY=$1; TAG=$2; PT=$3; export HOME=/tmp; cd /work/p3/c1; L=/work/p3/logs/c1-$TAG; mkdir -p $L
$PY -c "import torch;print('torch',torch.__version__,'hip',torch.version.hip, torch.cuda.get_device_name(0))" | tee $L/env.txt
stress() { # procs rounds env-label  (each proc: 20000 tiny launches + backward)
  local P=$1 R=$2 lab=$3 bad=0 tot=0
  for r in $(seq $R); do pids=(); for p in $(seq $P); do $PY torch_only.py 20000 bwd > $L/stress-$lab-p$P-r$r-$p.log 2>&1 & pids+=($!); done
    for pid in "${pids[@]}"; do wait $pid; rc=$?; tot=$((tot+1)); [ $rc -ne 0 ] && bad=$((bad+1)); done; done
  echo "STRESS $TAG $lab procs=$P: $bad/$tot processes crashed"; }
stress 1 3 default; stress 2 3 default; stress 4 3 default
ROCPROFILER_REGISTER_ENABLED=0 stress 4 3 rpr0
if [ "$PT" = yes ]; then cd /work/p3/c1/p3d
  for n in 0 2 4; do for r in 1 2 3; do $PY -m pytest tests/test_chamfer.py -q -p no:cacheprovider $( [ $n -gt 0 ] && echo "-n $n" ) > $L/pytest-n$n-r$r.log 2>&1; rc=$?
    echo "PYTEST $TAG -n $n round $r rc=$rc :: $(tail -1 $L/pytest-n$n-r$r.log | cut -c1-160) crashed-workers=$(grep -ciE 'crashed|node down|Segmentation|replacing crashed' $L/pytest-n$n-r$r.log)"; done; done
  for r in 1 2; do ROCPROFILER_REGISTER_ENABLED=0 $PY -m pytest tests/test_chamfer.py -q -p no:cacheprovider -n 4 > $L/pytest-rpr0-n4-r$r.log 2>&1; echo "PYTEST $TAG rpr0 -n 4 round $r rc=$? :: $(tail -1 $L/pytest-rpr0-n4-r$r.log | cut -c1-160) crashed-workers=$(grep -ciE 'crashed|node down|replacing crashed' $L/pytest-rpr0-n4-r$r.log)"; done
  cd /work/p3/c1
fi
if command -v gdb >/dev/null; then  # backtrace: 1 process under gdb + 3 concurrent stressors
  for t in 1 2 3; do for p in 1 2 3; do $PY torch_only.py 20000 bwd > /dev/null 2>&1 & done
    timeout 600 gdb -q -batch -ex 'set pagination off' -ex run -ex 'info sharedlibrary libhsa' -ex bt -ex 'thread apply all bt 12' --args $PY torch_only.py 20000 bwd > $L/gdb-$t.log 2>&1; wait
    if grep -q 'received signal' $L/gdb-$t.log; then echo "GDB try $t: crash captured: $(grep -m1 'received signal' $L/gdb-$t.log)"; break; else echo "GDB try $t: no crash"; fi; done
fi
