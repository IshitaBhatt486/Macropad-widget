# The maths

Two numbers at the top are calculated every two seconds.

**CPU.** Windows counts how long the processor was idle ($I$), in the kernel ($K$, which includes idle) and in programs ($U$). Only the change since the last look matters:

$$\text{CPU}=100\cdot\frac{(\Delta K+\Delta U)-\Delta I}{\Delta K+\Delta U}$$

The first look has nothing to compare with, so it shows nothing.

**Memory.** $\frac{\text{total}-\text{available}}{\text{total}}$, as Windows reports it.

**The grid.** Key $i$ (from 0 to 8) is in row $\lfloor i/3\rfloor$ and column $i\bmod3$.
