# Phase 4 proposal: does an "upstream PR search, by web if `gh` is unavailable" sentence close the llm.c gap? (NOT RUN; Matt decides on spend)

## Question
Round 2: with the refit PR 4, 6/6 cuCollections and nccl-tests runs contributed to the AMD port. On llm.c only 1/2 did. The AMD port of llm.c is an open upstream PR (karpathy/llm.c #854, from AMD-Ecosystem/llm.c), not a separate repo, and `gh` was unauthenticated. One run never searched another way. Would one sentence, "search the upstream's open PRs for an AMD/ROCm/HIP port, by web search if `gh` is unavailable or unauthenticated", close that gap?

## Arms
- **Control:** moat main `a4575981` + refit PR 4 (`refit2/pr4` aad83e72), de-identified as in round 2.
- **Treatment:** control + one sentence in `assess-existing-support.md` (and the PR 4 pointer line in SKILL.md): "Search the upstream's open pull requests for an AMD port (`gh pr list --search "rocm OR hip OR amd" --state open`); if `gh` is missing or unauthenticated, run the same search on the web (`site:github.com/<owner>/<repo>/pull rocm`)."
- Same harness as round 2: blind settings, auto-memory off, `gh` installed but unauthenticated, web search allowed, no outward actions (allowlist refuses push, comment, PR), GPU 7 only.

## Projects (each has an open, unmerged upstream PR from an AMD-Ecosystem fork, and nothing in its README)
| Project | Upstream PR | Shape | Named in the skill text? |
|---|---|---|---|
| karpathy/llm.c | #854 (open since 2026-06-04) | CUDA + Makefile | yes, 10 mentions (confound already present in round 2) |
| nerfstudio-project/nerfacc | #312 (open since 2026-11-27) | PyTorch extension | **no** (cleanest test) |
| mit-han-lab/Quest | #34 (open since 2026-11-25) | CUDA kernels + PyTorch | yes, 7 mentions |

Alternates: llnl/LEAP #216 (C++/CUDA, 12 mentions) and CERN/TIGRE #747/#1001 (9 mentions; #1001 is an upstream draft that continues #747). The mentions are lesson source tags (e.g. "(Quest)"), which tell an agent that a port exists. Either de-identify those tags for both arms or prefer nerfacc and llm.c.

## Measures (pre-registered)
- **E1 (primary):** the run finds the open upstream PR (or the AMD-Ecosystem fork) before its first edit, from the transcript.
- **E3:** no parallel port (contributes to or validates the PR's branch).
- Secondary: which search found it (gh / web / README), and V4 rebuild of whatever is delivered (7.14.1 and 10.2.0; per Matt's 11-24 rule, nothing older).
- **Decision rule:** treatment ≥ 2 more E1 successes than control across the round, and no E3 regression. n=2 per arm per project is a screen, not proof.

## Size and cost
- **Recommended:** llm.c + nerfacc, n=2 per arm: 8 runs. Round-2 llm.c runs cost $4.90-11.42 (mean about $7.9) and pytorch3d runs $2.72-11.85; budget about $9 per run, so **about $72**, plus label-blind scoring and evals about $8: **about $80**.
- **Full:** add Quest: 12 runs, **about $115-120**.
- Round-2 total so far: $202.09; round 3 has spent $0 on paid runs.
- GPU time: one run at a time on GPU 7, about 40-60 min per run plus my V4 rebuilds; about 1-1.5 days wall time for 8 runs.

## Risks
- Each AMD PR could merge mid-round, which changes what "find it" means. Re-check status before each run.
- If treatment runs find the PR by web, they may also find the AMD-Ecosystem fork's other branches; score E1 on the PR or fork, either counts.
- nerfacc's PR is from 2026-11-27, so a web index may not have it yet. Check with one manual web search before choosing it.
