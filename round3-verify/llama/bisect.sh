#!/bin/bash
B=/data/melliott/moat-testing/round3
while kill -0 1729400 2>/dev/null; do sleep 30; done
cd $B/p2/llama-bis && git bisect start 713fee7fb 4577932fa -- ggml tests/test-backend-ops.cpp && git bisect run $B/p2/bis-step.sh 2>&1 | tail -40 > $B/p2/logs/bisect-result.txt; git bisect log > $B/p2/logs/bisect-gitlog.txt; git bisect reset -q; echo "$(date -Is) BISECT DONE" >> $B/p2/logs/bisect.log
