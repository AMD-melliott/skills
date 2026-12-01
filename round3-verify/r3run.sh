#!/bin/bash
# Usage: r3run.sh <label> <image> <cmd...>  -- one container, GPU 7 only, as the invoking user, /work = round3.
# Waits while GPU 7 is in use; logs GPU 7 occupancy before and after to round3/occupancy.log.
B=/data/melliott/moat-testing/round3; LBL=$1; IMG=$2; shift 2
RENDER=$(readlink -f /dev/dri/by-path/pci-0000:e5:00.0-render)
snap() { local u v p pr; u=$(rocm-smi -d 7 --showuse 2>/dev/null | grep 'GPU use' | sed 's/.*: //'); v=$(rocm-smi -d 7 --showmemuse 2>/dev/null | grep 'VRAM%' | sed 's/.*: //'); p=$(rocm-smi -d 7 --showpower 2>/dev/null | grep -i 'Power (W)' | sed 's/.*: //'); pr=$(/opt/rocm/bin/amd-smi process -g 7 2>/dev/null | grep -E 'NAME|PID|VRAM_MEM' | tr -s ' ' | paste -sd' '); echo "use=${u}% vram=${v}% power=${p}W procs:[${pr}]"; }
while true; do u=$(rocm-smi -d 7 --showuse 2>/dev/null | grep 'GPU use' | sed 's/.*: //'); v=$(rocm-smi -d 7 --showmemuse 2>/dev/null | grep 'VRAM%' | sed 's/.*: //'); [ "${u:-0}" -le 5 ] && [ "${v:-0}" -le 2 ] && break; echo "$(date -Is) $LBL waiting: GPU 7 busy $(snap)" >> $B/occupancy.log; sleep 60; done
echo "$(date -Is) BEFORE $LBL [$IMG] $(snap)" >> $B/occupancy.log
docker run --rm --name "r3-$LBL" --user $(id -u):$(id -g) --device=/dev/kfd --device=$RENDER --group-add 44 --group-add 993 \
  --security-opt seccomp=unconfined --shm-size=16g -e HIP_VISIBLE_DEVICES=0 ${R3_ARGS:-} -v $B:/work -v $B/tools:/tools:ro -w /work "$IMG" "$@"
rc=$?; echo "$(date -Is) AFTER  $LBL rc=$rc $(snap)" >> $B/occupancy.log; exit $rc
