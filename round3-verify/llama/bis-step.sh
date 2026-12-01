#!/bin/bash
# git bisect run step (host). 0 = good (no FA failures), 1 = bad, 125 = skip.
B=/data/melliott/moat-testing/round3; C=$(git -C $B/p2/llama-bis rev-parse --short=9 HEAD)
R3_ARGS="-e BC=$C" $B/r3run.sh bis-$C rocm/dev-ubuntu-24.04:7.2.1-complete /work/p2/bis-in.sh; rc=$?
[ $rc -eq 125 ] && { echo "$(date -Is) bisect $C: build failed -> skip" | tee -a $B/p2/logs/bisect.log; exit 125; }
f=$(grep -c 'FLASH_ATTN_EXT.*FAIL$' $B/p2/logs/bis-$C.log 2>/dev/null); ok=$(grep -c ' OK$' $B/p2/logs/bis-$C.log 2>/dev/null)
echo "$(date -Is) bisect $C: ${ok:-0} OK, ${f:-?} FA FAIL" | tee -a $B/p2/logs/bisect.log
[ -z "$f" ] && exit 125; [ "$f" -gt 0 ] && exit 1; [ "${ok:-0}" -gt 100 ] || exit 125; exit 0
