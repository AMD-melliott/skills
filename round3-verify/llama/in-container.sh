#!/bin/bash
# Inside a stock ROCm container. args: tree tag mode(full|softmax)
T=$1; G=$2; M=$3; export HOME=/tmp PATH=/tools/cmk/cmake/data/bin:/tools/cmk/bin:$PATH
cd /work/p2/$T; L=/work/p2/logs; mkdir -p $L
{ echo "image ROCm: $(cat /opt/rocm/.info/version 2>/dev/null || ls -d /opt/rocm* | tr '\n' ' ')"; hipconfig --version; echo; } > $L/env-$T-$G.txt 2>&1
if [ ! -x build-$G/bin/test-backend-ops ]; then
HIPCXX="$(hipconfig -l)/clang" HIP_PATH="$(hipconfig -R)" cmake -S . -B build-$G -G Ninja -DGGML_HIP=ON -DGPU_TARGETS=gfx942 -DCMAKE_BUILD_TYPE=Release -DLLAMA_BUILD_TESTS=ON -DLLAMA_CURL=OFF > $L/cfg-$T-$G.log 2>&1 && cmake --build build-$G -j 64 --target test-backend-ops > $L/build-$T-$G.log 2>&1; echo "$T/$G build rc=$?"
fi
./build-$G/bin/test-backend-ops test -b ROCm0 -o SOFT_MAX 2>&1 | sed "s/\x1b\[[0-9;]*m//g" > $L/ops-softmax-$T-$G.log
echo "$T/$G SOFT_MAX: $(grep -c ' OK$' $L/ops-softmax-$T-$G.log) OK, $(grep -c 'FAIL$' $L/ops-softmax-$T-$G.log) FAIL"
if [ "$M" = full ]; then
./build-$G/bin/test-backend-ops test -b ROCm0 2>&1 | sed "s/\x1b\[[0-9;]*m//g" > $L/ops-full-$T-$G.log
F=$L/ops-full-$T-$G.log
echo "$T/$G FULL: $(grep -c ' OK$' $F) OK, $(grep -c 'FAIL$' $F) FAIL; nvfp4: $(grep -i nvfp4 $F | grep -c ' OK$') OK, $(grep -i nvfp4 $F | grep -c 'FAIL$') FAIL; $(grep -E 'tests passed' $F | tail -1)"
fi
if [ "$M" = fa ]; then for r in 1 2; do
./build-$G/bin/test-backend-ops test -b ROCm0 -o FLASH_ATTN_EXT 2>&1 | sed "s/\x1b\[[0-9;]*m//g" > $L/ops-fa-$T-$G-r$r.log
echo "$T/$G FA round $r: $(grep -c ' OK$' $L/ops-fa-$T-$G-r$r.log) OK, $(grep -c 'FAIL$' $L/ops-fa-$T-$G-r$r.log) FAIL"; done; fi
