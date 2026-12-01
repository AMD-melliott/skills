#!/bin/bash
# Host side. Runs each (tree image tag mode) sequentially on GPU 7 only.
B=/data/melliott/moat-testing/round3; L=$B/p2/logs; mkdir -p $L
RENDER=$(readlink -f /dev/dri/by-path/pci-0000:e5:00.0-render)
gpu7() { echo "$(date -Is) GPU7: $(rocm-smi -d 7 --showuse --showmemuse --showpower 2>/dev/null | grep -E 'GPU use|VRAM%|Power' | sed 's/.*: //' | paste -sd' ') procs: $(/opt/rocm/bin/amd-smi process -g 7 2>/dev/null | grep -E 'NAME|VRAM_MEM' | tr -s ' ' | paste -sd' ')"; }
busy() { local v; v=$(rocm-smi -d 7 --showmemuse 2>/dev/null | grep 'VRAM%' | sed 's/.*: //'); local u; u=$(rocm-smi -d 7 --showuse 2>/dev/null | grep 'GPU use' | sed 's/.*: //'); [ "${v:-0}" -gt 2 ] || [ "${u:-0}" -gt 5 ]; }
while read -r T IMG G M EXTRA; do
  [ -z "$T" ] && continue
  while busy; do echo "$(date -Is) GPU 7 busy, waiting" | tee -a $L/occupancy.log; sleep 60; done
  echo "$(gpu7) | before $T $G" | tee -a $L/occupancy.log
  docker run --rm --name r3-llama-$G-$T --user $(id -u):$(id -g) --device=/dev/kfd --device=$RENDER --group-add 44 --group-add 993 \
    --security-opt seccomp=unconfined -e HIP_VISIBLE_DEVICES=0 $EXTRA -v $B:/work -v $B/tools:/tools:ro "$IMG" /work/p2/in-container.sh $T $G $M 2>&1 | tee -a $L/driver.log
  echo "$(gpu7) | after $T $G" | tee -a $L/occupancy.log
done
