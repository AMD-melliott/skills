# Round 3 drafts (not filed, not posted)

Nothing here has been filed, commented or posted. Each needs Matt's decision; llama.cpp text must be written by Matt (repo rule on AI-written content), so the llama.cpp item is facts only.

## D1. C1 (torch 2.14.1+rocm7.2 wheel, multi-process crash): comment for ROCm/rocm-systems #16900, not a new issue

Duplicate search (2026-12-01, `gh search issues`, open and closed): ROCm/rocm-systems, ROCm/ROCR-Runtime, ROCm/rocprofiler-sdk, ROCm/rocprofiler-register, pytorch/pytorch, for "InterceptQueue StoreRelaxed", "StoreRelaxed segfault", "libhsa-runtime64 segfault multiprocess", "rocprofiler-register crash", "ROCPROFILER_REGISTER_ENABLED".

- rocm-systems #16900 (open, 2026-11-26): rocprofiler-sdk host crash (SIGSEGV / heap corruption) with the torch 2.14.0+rocm7.2 wheel's bundled rocprofiler-sdk 1.1.0, MI350X; `InterceptQueue::StoreRelaxed` among the fault sites; fixed by `ROCPROFILER_REGISTER_ENABLED=0`; "a fully eager loop ... crashes the same way". **Same defect family as C1.**
- pytorch/pytorch #182719 (closed 2026-06-18, no linked fix): same `InterceptQueue::StoreRelaxed` null call from `rocprofiler::hip::hip_api_impl`, bisected to Kineto's rocprofiler-sdk bump; MI350.
- rocm-systems #15893 (open): InterceptQueue lost-wakeup deadlock under rocprofiler-sdk interception (graph replay; different symptom). #14586 (open): tracing crashes graph replay (different trigger).

Proposed comment on #16900 (facts only):

> Same crash on MI300X (gfx942) with the torch 2.14.1+rocm7.2 wheel, without HIP graphs, and only when several processes share the GPU.
>
> Environment: `rocm/dev-ubuntu-24.04:7.2.1-complete` plus `pip install torch==2.14.1 --index-url https://download.pytorch.org/whl/rocm7.2`. The wheel ships `torch/lib/libhsa-runtime64.so`, `librocprofiler-register.so` and `librocprofiler-sdk.so`. One MI300X visible.
>
> Repro (`repro.py`): 20,000 tiny autograd ops, then backward:
> ```python
> import sys, torch
> x = torch.randn(3, 3, device="cuda", requires_grad=True)
> acc = torch.zeros((), device="cuda")
> for i in range(20000):
>     acc = acc + torch.dot(x[i % 3], x[(i + 1) % 3]) * 0.5
> acc.backward(); torch.cuda.synchronize(); print("ok")
> ```
> Run N copies at once (`for i in $(seq N); do python repro.py & done; wait`), 3 rounds:
>
> | wheel | N=1 | N=2 | N=4 | N=4, `ROCPROFILER_REGISTER_ENABLED=0` |
> |---|---|---|---|---|
> | 2.14.1+rocm7.2 (bundled ROCr/rocprofiler-sdk) | 0/3 crash | 0/6 | **12/12** | 0/12 |
> | 2.15.0+rocm10.0 (no bundled ROCr) | 0/3 | 0/6 | 0/12 | 0/12 |
> | 2.17.0.dev20261201+rocm10.1 (rocm-sdk wheels) | 0/3 | 0/6 | 0/12 | 0/12 |
> | 2.17.0.dev20261201+rocm10.2 (rocm-sdk wheels) | 0/3 | 0/6 | 0/12 | 0/12 |
>
> 11 of the 12 crashes died on a signal with no output. One raised `TypeError: unsupported operand type(s) for *: 'Tensor' and 'float'` on a line that ran thousands of times before. pytorch3d's test suite hits the same thing with `pytest -n 4` (1 of 3 runs on `tests/test_chamfer.py`; 0 of 3 with `-n 0` or `-n 2`).
>
> With all four processes under gdb, all four crashed on the first try, at a different place each time, which fits the memory corruption described above:
> - `hsa_signal_store_relaxed` (wheel's `libhsa-runtime64.so`) jumping to `0x229380`, from HIP `VirtualGPU::ManagedBuffer::Acquire` in `submitKernelInternal`;
> - `hsa_signal_load_relaxed`, from `VirtualGPU::HwQueueTracker::ActiveSignal` in `dispatchBarrierPacket` / `submitMarker`;
> - twice inside corrupted torch objects (`c10::TensorImpl::requires_grad`, `c10::StorageImpl::throw_data_ptr_access_error`).
>
> In an earlier pytorch3d run (46 of 46 gdb traces), the frame was `rocr::core::InterceptQueue::StoreRelaxed` calling a null function pointer, from ROCr's `AsyncEventsLoop` thread or a blit-copy dispatch.

Alternative if a new issue is preferred (target rocm-systems, `projects/rocprofiler-sdk` + `projects/rocr-runtime`): title `[rocprofiler-sdk] Concurrent processes crash in InterceptQueue::StoreRelaxed with torch 2.14.1+rocm7.2 wheel (MI300X); fixed by ROCPROFILER_REGISTER_ENABLED=0`, body as above. Not recommended: #16900 already covers the component, the wheel family and the workaround.

## D2. llama.cpp FLASH_ATTN_EXT on MI300X: facts for Matt (do not post AI-written text)

Facts only (no comment text; the repo's AI-content rule means Matt writes anything posted). No existing issue found (searched "kv_rows", "FLASH_ATTN_EXT HIP", "vec flash attention", 2026-12-01).

- **Symptom:** `test-backend-ops test -b ROCm0 -o FLASH_ATTN_EXT` on MI300X (gfx942), stock `rocm/dev-ubuntu-24.04` images, Release, `-DGPU_TARGETS=gfx942`:
  - master `b9073e548` (2026-12-01): 365 FAIL on ROCm 7.2.1 and 10.1.0 (identical case lists), 382 on 10.2.0 (the same 365 + 17 at nb=3, kv=113); deterministic (two rounds identical).
  - `4577932fa` (2026-11-18): 4371/4371 pass on 7.2.1.
- **Failing cases:** all nb=1 (decode, vec kernel) except the 10.2.0 extras; kv_view=1; hsk 64/128/256; f32/f16/q4_1/q5_0/q5_1 K/V; ERR 0.02-0.03 against 5e-4. Same shapes with other types/masks pass.
- **Bisect** (`git bisect run` over `ggml/` + `tests/test-backend-ops.cpp`, 7 steps, ROCm 7.2.1): first bad commit **`ec3dac264` "HIP: implement a ddp path for sum reduction operator" (#32215, merged 2026-11-28)**. Its parent is good.
- **Isolation at `ec3dac264`:**
  - changing fattn-vec's `warp_reduce_sum<WARP_SIZE, true>` back to the default `warp_reduce_sum` (all lanes): still 365 FAIL, so it is not the lane0-only variant alone;
  - disabling the `GGML_USE_HIP` DPP branch in `warp_reduce_sum_impl` (shuffle loop for all widths): **4442/4442 pass**.
  So the DPP/ds_swizzle reduction path added by #32215 gives wrong sums in the FA vec kernel on gfx942 (wave64). Not established: which DPP step is wrong (a candidate to check is the width-64 sequence `row_bcast:15`, `row_bcast:31`, then `wave_ror:1` / `shfl(x, 63)`), and whether other users of `warp_reduce_sum` (mmvq, mmvf, norm, cross-entropy, gated_delta_net, count-equal) are also wrong; their test-backend-ops cases pass.
- **Not affected:** SOFT_MAX and NVFP4 (all pass on all three releases at master).
- **Where a person might report:** a new llama.cpp issue referencing #32215 (author uvos), or a comment on #32215. Logs: `round3-verify/llama/` on `moat-testing-results`.

## D3. llama.cpp #32852 / #32897: nothing to post

#32897 verified on MI300X (gfx942) with ROCm 7.2.1, 10.1.0 and 10.2.0: `test-backend-ops -o SOFT_MAX` 242/242 at master `b9073e548`; the parent of the fix (`2a487782f`) fails 5 SOFT_MAX cases on 7.2.1 and 10.2.0. If Matt wants to thank or confirm on #32852, a person writes it.

## D4. libhipcxx strong CAS (for Jeff's ROCm/libhipcxx #45; record only, no comment)

ROCm 10.1.0 and 10.2.0 bundled `hipccl` (`/opt/rocm/include/hipccl`), `cuda::atomic_ref<T, thread_scope_device>::compare_exchange_strong`, 524,288,000 CAS per row on MI300X: uint8 393,216,000 spurious failures (75%), uint16 262,144,000 (50%), uint32 0. Raw `__hip_atomic_compare_exchange_strong` 0/0/0; raw weak 75%/50%. Still present in 10.2.0.

## D5. RCCL: no filing

- fp8 avg / PreMulSum single-rank abort: reproduced on 7.2.1 and 10.1.0 (`Cannot find Symbol ... oneRankReduce<FuncPreMulSum<__hip_fp8_e4m3/e5m2>>`), gone on 10.2.0 (passes, PreMulSum value correct). This is rocm-systems #10374. Nothing to file.
- rccl-tests `all_reduce_bias` (C3): see Testing Log; release-bound, fixed on 10.2.0. Nothing to file.
