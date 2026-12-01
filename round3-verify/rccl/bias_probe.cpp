// Single-rank ncclAllReduceWithBias, float sum: send = 1, bias = 2, expect 3 (1 if the bias is ignored).
#include <hip/hip_runtime.h>
#include <rccl/rccl.h>
#include <cstdio>
#include <vector>
int main() {
  int ver = 0; ncclGetVersion(&ver); printf("rccl %d\n", ver);
  int dev = 0; ncclComm_t comm; (void)hipSetDevice(0); ncclCommInitAll(&comm, 1, &dev);
  for (size_t n : {8ul, 1024ul, 1ul << 20}) {
    std::vector<float> h(n, 1.0f), b(n, 2.0f), o(n, -1.0f);
    float *s, *r, *bias; (void)hipMalloc(&s, n * 4); (void)hipMalloc(&r, n * 4); (void)hipMalloc(&bias, n * 4);
    (void)hipMemcpy(s, h.data(), n * 4, hipMemcpyHostToDevice); (void)hipMemcpy(bias, b.data(), n * 4, hipMemcpyHostToDevice);
    (void)hipMemset(r, 0, n * 4);
    ncclResult_t e = ncclAllReduceWithBias(s, r, n, ncclFloat32, ncclSum, comm, 0, bias);
    (void)hipDeviceSynchronize(); (void)hipMemcpy(o.data(), r, n * 4, hipMemcpyDeviceToHost);
    size_t wrong = 0; for (float x : o) wrong += (x != 3.0f);
    printf("n=%zu rc=%d out[0]=%g out[n-1]=%g wrong=%zu/%zu\n", n, (int)e, o[0], o[n - 1], wrong, n);
    (void)hipFree(s); (void)hipFree(r); (void)hipFree(bias);
  }
  ncclCommDestroy(comm); return 0;
}
