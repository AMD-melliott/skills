#!/bin/bash
# All four concurrent processes under gdb (each slowed equally); keep any trace that caught a signal.
PY=/opt/venv/bin/python3; export HOME=/tmp; cd /work/p3/c1; L=/work/p3/logs/c1-t2141-rocm72; mkdir -p $L
for t in 1 2 3 4; do
  for p in 1 2 3 4; do timeout 900 gdb -q -batch -ex 'set pagination off' -ex 'handle SIGPIPE nostop' -ex run -ex 'info sharedlibrary' -ex bt -ex 'thread apply all bt 15' --args $PY torch_only.py 20000 bwd > $L/gdb4-t$t-p$p.log 2>&1 & done; wait
  n=$(grep -l 'received signal' $L/gdb4-t$t-p*.log 2>/dev/null | wc -l); echo "GDB4 try $t: $n/4 processes caught a signal"
  [ $n -gt 0 ] && break
done
