#!/bin/bash
# In-container bisect step: incremental build + FA-only test. $BC = commit label.
export HOME=/tmp PATH=/tools/cmk/cmake/data/bin:/tools/cmk/bin:$PATH; cd /work/p2/llama-bis
HIPCXX="$(hipconfig -l)/clang" HIP_PATH="$(hipconfig -R)" cmake -S . -B build -G Ninja -DGGML_HIP=ON -DGPU_TARGETS=gfx942 -DCMAKE_BUILD_TYPE=Release -DLLAMA_BUILD_TESTS=ON -DLLAMA_CURL=OFF >/tmp/cfg.log 2>&1 \
  && cmake --build build -j 64 --target test-backend-ops >/tmp/b.log 2>&1 || { tail -5 /tmp/b.log; exit 125; }
./build/bin/test-backend-ops test -b ROCm0 -o FLASH_ATTN_EXT 2>&1 | sed "s/\x1b\[[0-9;]*m//g" > /work/p2/logs/bis-$BC.log
exit 0
