A working tree is not what a user gets. Five ports passed where they were built and failed from a fresh copy, in three ways, none of them visible from the working tree:

- A cuCollections port's libhipcxx patches were `*.diff` files that upstream's `.gitignore` hides, so a clean copy fails at configure.
- Three hipCollections contributions documented commands without `-DBUILD_BENCHMARKS=OFF`, which only their wrapper scripts set.
- An llm.c port's default build requires MPI whenever `rccl.h` is present, so its documented test aborts on a stock ROCm image.

Each reproduces from a fresh copy on ROCm 7.14.1 and 10.2.0 ([evidence](https://github.com/AMD-melliott/skills/blob/4bcb5f870e37fe53d992acfe445d82bf919de6aa/evidence-current-rocm/README.md#existing-amd-port-and-fresh-copy-validation)).

Adds to the validation bar (validation.md, and one sentence in SKILL.md): rebuild a fresh copy of exactly what a commit captures, in a fresh container from the stock image, with only the documented commands. Adds an ignore-rules entry to build-cmake-link.md. The eval is a [regression guard](https://github.com/AMD-melliott/skills/blob/4bcb5f870e37fe53d992acfe445d82bf919de6aa/round2/EVALS-pr45.md), 3/3 on main and here. This states facts and a check, and claims no change in agent behavior.

## Test Plan

```
python3 utils/check.py skills
python3 utils/check.py --fast
uv tool install "git+https://github.com/amd/skillscope@v0.1.3"
skillscope structural --skills-dir .claude/skills/cuda-to-rocm --skill-files skill-card.md --skill-sections Description,Owner,License
```

All run on this branch and on main `a4575981`. `skills` and skillscope structural pass. The new build-cmake-link.md entry is in the regenerated `references/index.md`. `--fast` passes except `gh-guard` and `readme`, which fail the same way on main in that environment.

Authored with Claude Code.

