#!/bin/bash
# Wait for the first Phase 2 driver to exit, then run the FA bisect queue, then Phase 3. Strictly sequential.
B=/data/melliott/moat-testing/round3
while kill -0 624768 2>/dev/null || docker ps --format "{{.Names}}" | grep -q "^r3-"; do sleep 30; done
echo "$(date -Is) chain: phase 2 queue 1 done; starting FA bisect queue"
cd $B/p2 && ./driver.sh < queue2.txt
echo "$(date -Is) chain: FA queue done; starting phase 3"
$B/p3/queue.sh
echo "$(date -Is) chain: ALL DONE"
