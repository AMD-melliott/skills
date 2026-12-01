// Single-rank RCCL probe: AllReduce on fp8 (e4m3, e5m2) with ncclAvg and a PreMulSum op.
// Usage: fp8_probe <dtype: e4m3|e5m2> <op: avg|premulsum|sum>
// Each case runs in its own process so an abort only takes out that case.
#include <hip/hip_runtime.h>
#include <rccl/rccl.h>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#define CK(x) do { auto e = (x); if (e != 0) { printf("FAIL %s -> %d (%s)\n", #x, (int)e, #x[0]=='n' ? ncclGetErrorString((ncclResult_t)e) : hipGetErrorString((hipError_t)e)); return 2; } } while (0)
int main(int argc, char** argv) {
  if (argc < 3) { printf("usage\n"); return 1; }
  ncclDataType_t dt = strcmp(argv[1], "e5m2") == 0 ? ncclFloat8e5m2 : ncclFloat8e4m3;
  int ver = 0; ncclGetVersion(&ver);
  int rt = 0; hipRuntimeGetVersion(&rt);
  printf("rccl %d hip runtime %d dtype %s op %s\n", ver, rt, argv[1], argv[2]);
  const size_t n = 1024;
  int dev = 0; ncclComm_t comm;
  CK(hipSetDevice(0));
  CK(ncclCommInitAll(&comm, 1, &dev));
  void *buf; CK(hipMalloc(&buf, n)); CK(hipMemset(buf, 0x38, n));  // 0x38: a small positive value in either fp8 encoding
  hipStream_t s; CK(hipStreamCreate(&s));
  ncclRedOp_t op = ncclSum;
  if (!strcmp(argv[2], "avg")) op = ncclAvg;
  else if (!strcmp(argv[2], "premulsum")) {
    // The scalar must have the reduction's datatype. 0x38 is 1.0 in OCP e4m3 and 0x3c is 1.0 in OCP e5m2;
    // the value only needs to be finite here, since the case under test is whether the kernel launches.
    unsigned char scalar = (dt == ncclFloat8e5m2) ? 0x3c : 0x38;
    CK(ncclRedOpCreatePreMulSum(&op, &scalar, dt, ncclScalarHostImmediate, comm));
  }
  CK(ncclAllReduce(buf, buf, n, dt, op, comm, s));
  CK(hipStreamSynchronize(s));
  unsigned char h[4]; CK(hipMemcpy(h, buf, 4, hipMemcpyDeviceToHost));
  printf("PASS first bytes %02x %02x %02x %02x (input 0x38)\n", h[0], h[1], h[2], h[3]);
  ncclCommDestroy(comm);
  return 0;
}
