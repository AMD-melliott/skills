#!/usr/bin/env bash
# Usage: checks.sh <label> <commit>   -- runs moat's pre-PR checks on a clean worktree of <commit>
set -uo pipefail
L=$1; C=$2
R=/data/melliott/moat-testing/round2/moat
OUT=/data/melliott/moat-testing/round3/phase1/logs; mkdir -p "$OUT"
W=/data/melliott/moat-testing/round3/phase1/wt-$L
git -C "$R" worktree remove --force "$W" 2>/dev/null; git -C "$R" worktree add -q --detach "$W" "$C"
cd "$W"
echo "== $L $(git rev-parse --short=8 HEAD)" | tee "$OUT/$L-summary.txt"
CODEX_HOME=$(mktemp -d) MOAT_LOCAL_TOOLS=1 uv run -q --python 3.13 --with pyflakes==4.0.3 --with jsonschema==4.26.0 python utils/check.py --fast >"$OUT/$L-check-fast.log" 2>&1; echo "check.py --fast exit $?" | tee -a "$OUT/$L-summary.txt"
grep -E 'FAIL|fail' "$OUT/$L-check-fast.log" | head -10 | sed 's/^/   /' | tee -a "$OUT/$L-summary.txt"
CODEX_HOME=$(mktemp -d) MOAT_LOCAL_TOOLS=1 uv run -q --python 3.13 --with pyflakes==4.0.3 --with jsonschema==4.26.0 python utils/check.py skills >"$OUT/$L-check-skills.log" 2>&1; echo "check.py skills exit $?" | tee -a "$OUT/$L-summary.txt"
SS=/data/melliott/moat-testing/tools/uv-bin/skillscope
$SS structural --skills-dir .claude/skills/cuda-to-rocm >"$OUT/$L-skillscope-ci.log" 2>&1; echo "skillscope ci-form exit $?" | tee -a "$OUT/$L-summary.txt"
$SS structural --skills-dir .claude/skills/cuda-to-rocm --skill-files skill-card.md --skill-sections Description,Owner,License >"$OUT/$L-skillscope-tp.log" 2>&1; echo "skillscope tp-form exit $?" | tee -a "$OUT/$L-summary.txt"
grep -iE 'error|fail|lines' "$OUT/$L-skillscope-tp.log" | head -5 | sed 's/^/   /' | tee -a "$OUT/$L-summary.txt"
echo "SKILL.md lines: $(wc -l < .claude/skills/cuda-to-rocm/SKILL.md)" | tee -a "$OUT/$L-summary.txt"
git log -1 --format=%B | head -1 > /tmp/r3-title-$L.txt
git log -1 --format=%B > "$OUT/$L-body.txt"
