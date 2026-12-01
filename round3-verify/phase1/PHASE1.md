# Round 3, phase 1: PR 4 and PR 5 refit onto moat main a4575981 (2026-12-01)

No GPU. Local branches in `/data/melliott/moat-testing/round2/moat` (not pushed).

| PR | Fork head (11-25, base f04e9e50) | Local refit | Rebase | Diff vs main |
|---|---|---|---|---|
| 4 existing-amd-port | c29dce6e | `refit2/pr4` aad83e72 | clean | 3 files, +40 -1 |
| 5 fresh-copy-validation | cfb309ad | `refit2/pr5` 87be608b | conflict in SKILL.md validation-bar paragraph (#68 rewrote it); resolved by appending PR 5's one sentence to main's paragraph | 5 files, +29 -1 |

## What changed on main since f04e9e50 (cuda-to-rocm)
- 549a0fa3 (Jeff): generated entry index moved from SKILL.md to references/index.md. SKILL.md 522 -> 150 lines; skillscope's 500-line limit no longer bites.
- 49b0eadc (#68) with Jeff's 20a192ad: "largest problem size" -> "a problem size past each size-dependent threshold"; driver-range caveat.
- 2df61d35 (Jeff): warp-1.14/1.15 lessons (manylinux wheel entry in build-cmake-link.md, MEMPOOL_HANDLE, torch-build ROCm in strategy-b-torch.md).
- Overlap re-check: no new text on main covers PR 4 (stop-to-ask / same-run contribute / "keep the CUDA build unchanged") or PR 5 (ignore rules, fresh-copy validation). Older overlaps (diagnosis.md fresh-clone, platform-limits.md staged copy) predate the 11-23 refit and were already handled.

## Fixes made during the refit
- PR 5: `references/index.md` regenerated (`utils/gen_skill_index.py`); without it `check.py skills` fails (index stale), because the new build-cmake-link.md entry must be listed. Generator-level fix, as Jeff did on #66.
- PR 5: the conflict-resolution commit lost the `## Test Plan` heading (git's default message cleanup strips `#` lines); restored with `--cleanup=verbatim`.
- Both: Test Plan rewritten for main a4575981 (adds `check.py skills` like Jeff's commits; drops the obsolete 522-line skillscope sentence).
- Spelling: no British spellings in added text or bodies. Long lines follow each host file's convention (assess-existing-support.md and validation.md are one paragraph per line).

## Checks (logs in `logs/`)
| | check.py --fast | check.py skills | skillscope structural (CI form / Test Plan form) | pr_intent --check-title | CI pr_intent | prose.py body | SKILL.md lines |
|---|---|---|---|---|---|---|---|
| main a4575981 | fail: gh-guard, readme | pass | 0 / 0 | n/a | n/a | n/a | 150 |
| refit2/pr4 aad83e72 | fail: gh-guard, readme (same as main) | pass | 0 / 0 | title ok | INFRA | clean | 152 |
| refit2/pr5 87be608b | fail: gh-guard, readme (same as main) | pass | 0 / 0 | title ok | INFRA | clean | 151 |

PR 4 + PR 5 merge cleanly with each other (`git merge-tree`).
Env: `CODEX_HOME=$(mktemp -d) MOAT_LOCAL_TOOLS=1 uv run --python 3.13 --with pyflakes==4.0.3 --with jsonschema==4.26.0 python utils/check.py ...`; skillscope v0.1.3.
