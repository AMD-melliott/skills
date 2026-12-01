# Pure-PyTorch reproducer: many tiny GPU kernels on the autograd graph, then backward.
import sys, torch
dev = torch.device("cuda:0")
n = int(sys.argv[1]); do_bwd = sys.argv[2] == "bwd"
x = torch.randn(3, 3, device=dev, requires_grad=True)
acc = torch.zeros((), device=dev)
for i in range(n):
    a = x[i % 3]
    b = x[(i + 1) % 3]
    acc = acc + torch.dot(a, b) * 0.5
if do_bwd:
    acc.backward()
torch.cuda.synchronize()
print("ok")
