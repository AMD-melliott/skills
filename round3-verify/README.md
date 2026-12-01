# Round 3: PR refresh and upstream-fix retests (2026-12-01, tme-server, MI300X GPU 7 only)

Nothing outward-facing was done: no issues, comments, PRs or pushes outside this branch. No paid agent runs.

## Environment
| Item | Value |
|---|---|
| GPU | one MI300X (gfx942, wave64), PCI e5:00.0 (`renderD184`), `HIP_VISIBLE_DEVICES=0` in each container |
| Images | `rocm/dev-ubuntu-24.04:7.2.1-complete` (HIP 7.2.53211, RCCL 2.27.7), `:10.1.0-full` (HIP 7.16.26385, RCCL 2.30.7), `:10.2.0-full` (HIP 7.17.26434, RCCL 2.32.3); `moat-p3d-rocm721` = 7.2.1 image + `torch==2.14.1` (rocm7.2 index); `moat-p3d-rocm101` = 10.1.0 image + torch 2.15.0+rocm10.0; venvs with `torch==2.17.0.dev20261201+rocm10.1/10.2` (nightly) in the 10.1.0/10.2.0 images |
| Containers | run as the invoking user; cmake 4.5.1/ninja from a read-only wheel dir |
| GPU 7 occupancy | 24 BEFORE/AFTER snapshots in `occupancy.log`: always 0-1% use, 0% VRAM, about 140 W, only the `gpuagent` metrics daemon open (0 B); no waits needed |

## Phase 1: PR 4 / PR 5 refit onto moat main `a4575981` (no GPU)
See `phase1/PHASE1.md`. `refit2/pr4` `aad83e72` (clean rebase), `refit2/pr5` `87be608b` (SKILL.md conflict with #68 resolved; `references/index.md` regenerated). Both pass `check.py skills`, skillscope structural (exit 0), title, prose; `--fast` fails only gh-guard/readme, as on main. Not pushed.

## Phase 2: llama.cpp upstream fixes on MI300X
`test-backend-ops test -b ROCm0`, master `b9073e548` (2026-12-01; contains #32790 `8cb0d98cc` and #32897 `4c92c5bfb`).

| Check | 7.2.1 | 10.1.0 | 10.2.0 |
|---|---|---|---|
| SOFT_MAX at master | 242/242 | 242/242 | 242/242 |
| SOFT_MAX at `2a487782f` (parent of #32897) | 5 FAIL | - | 5 FAIL |
| NVFP4 cases in the full run (#32790) | 377/377 | 377/377 | 377/377 |
| Full suite | 21953/22318 | 21953/22318 | 21936/22318 |
| of which FLASH_ATTN_EXT failures | 365 | 365 (same list) | 382 (the 365 + 17) |

The 11-18 baseline (`4577932fa`, 7.2.1) failed 361: 358 NVFP4 + 3 SOFT_MAX. Both are fixed upstream.

**New regression:** FLASH_ATTN_EXT, deterministic (2 identical rounds). `4577932fa`: 4371/4371. Bisect (`llama/logs/bisect*.txt|log`): first bad commit **`ec3dac264` "HIP: implement a ddp path for sum reduction operator" (#32215)**. At `ec3dac264`: reverting fattn-vec to the all-lane `warp_reduce_sum` leaves 365 FAIL; disabling the HIP DPP branch in `warp_reduce_sum_impl` gives 4442/4442. Facts for a report are in `DRAFTS.md` D2.

## Phase 3: ROCm 10.x retests
| Item | 7.2.1 | 10.1.0 | 10.2.0 |
|---|---|---|---|
| RCCL fp8 single-rank AllReduce `sum` (`rccl/fp8_probe.cpp`) | pass | pass | pass |
| fp8 `avg` | **abort**: `Cannot find Symbol ... oneRankReduce<FuncPreMulSum<__hip_fp8_e4m3/e5m2>>` | **abort** (same) | **pass** |
| fp8 PreMulSum (fp8 scalar) | **abort** (same) | **abort** | **pass** (0x38*0x38 -> 0x30, i.e. 0.5*0.5 = 0.25 in FNUZ) |
| rccl-tests `all_reduce_bias_perf` (rocm-systems `45dfe66ff0`, 1 rank, `-d all -o all`) | rc 134; **every dtype wrong** (#wrong about count) + fp8 avg abort | rc 134; non-fp8 all pass; **fp8 aborts for every op** (`oneRankReduce<FuncSum<fp8>>` missing) | **rc 0, all pass** |
| `ncclAllReduceWithBias` float sum, send 1 + bias 2 (`rccl/bias_probe.cpp`) | **returns 1: bias ignored** (8, 1024, 1M elements) | 3 (correct) | 3 (correct) |
| libhipcxx bundled `hipccl`, strong CAS spurious failures u8/u16/u32 | - | 75% / 50% / 0 | **75% / 50% / 0** (still present) |

The RCCL fp8 aborts match rocm-systems #10374 (fixed for 10.2). The 7.2.1 bias result is release-bound and fixed in 10.1.0. The ROCm 10.2 RCCL is 2.32.3 (`rccl 23203`).

**C1 (HSA crash with torch 2.14.1+rocm7.2):** plain-torch repro `c1/torch_only.py` (20,000 tiny autograd ops, then backward), N concurrent processes, 3 rounds:

| torch | N=1 | N=2 | N=4 | N=4, `ROCPROFILER_REGISTER_ENABLED=0` |
|---|---|---|---|---|
| 2.14.1+rocm7.2 (bundles libhsa-runtime64, rocprofiler-register, rocprofiler-sdk) | 0/3 | 0/6 | **12/12** | 0/12 |
| 2.15.0+rocm10.0 | 0/3 | 0/6 | 0/12 | 0/12 |
| 2.17.0.dev20261201+rocm10.1 | 0/3 | 0/6 | 0/12 | 0/12 |
| 2.17.0.dev20261201+rocm10.2 | 0/3 | 0/6 | 0/12 | 0/12 |

pytorch3d `tests/test_chamfer.py` (2.14.1 wheel): `-n 0` 3/3 clean, `-n 2` 3/3 clean, `-n 4` 1 of 3 runs lost a worker (SIGSEGV), `-n 4` with the variable 2/2 clean. gdb, 1 process traced + 3 untraced: 0 of 3 tries crashed. All 4 traced: 4/4 crashed on the first try, at different sites (`hsa_signal_store_relaxed` jumping to a bad address, `hsa_signal_load_relaxed`, two corrupted torch objects): `c1/c1-t2141-rocm72/gdb4-*.log`. Duplicate search: rocm-systems #16900 (open) is the same family. Draft comment: `DRAFTS.md` D1.

## Phase 4
Proposal only, not run: `PHASE4-PROPOSAL.md`.
