assess-existing-support.md already says not to duplicate AMD's own work, but SKILL.md only says to check. Blind ports that found AMD's port built a parallel one anyway: two cuCollections ports recorded ROCm/hipCollections as AMD's own and re-ported because it lagged upstream.

This adds the rule to assess-existing-support.md, with one sentence in SKILL.md (two added lines). When the check finds an authoritative AMD port and the request was to port, state the verdict and take the path in the same run: contribute the gap to a local clone of the AMD port, or validate it as it is. "Keep the CUDA build unchanged" is met by leaving the repo unchanged. An earlier version that stopped to ask delivered nothing in 4 of 4 runs.

Blind screens, n=2 per arm ([phase 1b](https://github.com/AMD-melliott/skills/blob/4bcb5f870e37fe53d992acfe445d82bf919de6aa/round2/RESULTS-phase1b.md), [phase 2](https://github.com/AMD-melliott/skills/blob/4bcb5f870e37fe53d992acfe445d82bf919de6aa/round2/RESULTS-phase2.md)):

- cuCollections and nccl-tests: 6 of 6 runs with this text contributed to the AMD port (4 with this change alone, 2 combined with the other branches), against 0 of 4 without.
- llm.c: 1 of 2 against 0 of 2. pytorch3d: 2 of 2 in both arms (upstream already has AMD support).
- The contributions rebuild from a fresh clone and pass on ROCm 7.14.1 and 10.2.0 ([evidence](https://github.com/AMD-melliott/skills/blob/4bcb5f870e37fe53d992acfe445d82bf919de6aa/evidence-current-rocm/README.md#existing-amd-port-and-fresh-copy-validation)). rccl-tests ran on 10.2.0 only, because unmodified rccl-tests does not compile against 7.14.1's RCCL.

Not claimed: when the verdict is written (before the first edit in 0 of 14 runs). The screens' control predates main's current assess-existing-support.md, so whether main alone already does this is untested. The two evals are [regression guards](https://github.com/AMD-melliott/skills/blob/4bcb5f870e37fe53d992acfe445d82bf919de6aa/round2/EVALS-pr45.md): 3/3 and 2/3 on main, 3/3 and 3/3 here.

## Test Plan

```
python3 utils/check.py skills
python3 utils/check.py --fast
uv tool install "git+https://github.com/amd/skillscope@v0.1.3"
skillscope structural --skills-dir .claude/skills/cuda-to-rocm --skill-files skill-card.md --skill-sections Description,Owner,License
```

All run on this branch and on main `a4575981`. `skills` and skillscope structural pass. `--fast` passes except `gh-guard` and `readme`, which fail the same way on main in that environment.

Authored with Claude Code.

