# Final Project Draft — CS633

**Title:** Parallel Quant Methods on 3-D Domains: Heston PDE Solver + LOB Tensor Analytics

## Why 3-D Decomposition Helps in Quant
- Natural 3-axis mappings:
  - PDE pricing: \((S, v, t) \rightarrow \text{price, variance, time}\).
  - Microstructure: \((\text{symbol}, \text{event}, \text{level})\).
- Local stencils and rolling windows require neighbor faces only → halo exchange scales.
- Collective metrics (errors, Sharpe, t-stats) reduce via `MPI_Allreduce`.
- Overlap compute with comms → lower latency per step.

## Module A — Heston PDE on \((S, v, t)\)
**Goal.** Price options and compute Greeks on a 3-D grid with proofs and speedups.

### Numerics
- Discretize Heston backward PDE using ADI or explicit 7-point stencil.
- Boundary conditions: absorbing at far wings, Neumann at \(S = 0\).
- Convergence proof targets: first order in \(t\), second order in \(S, v\).

### MPI Layout
- 3-D Cartesian topology \((P_S, P_v, P_t)\).
- Local block size: \([n_S + 2h, n_v + 2h, n_t + 2h]\) with halo width \(h = 1\).
- Non-blocking 6-face `MPI_Isend`/`MPI_Irecv`; compute interior while comms progress.

### Outputs & Targets
- Prices and Greeks (Δ, Γ, Vega) via centered differences.
- Error vs semi-analytic reference (characteristic-function pricer).
- Strong/weak scaling; efficiency vs cores.
- Targets: <1% pricing error at final time vs reference; ≥7× speedup on 8 ranks; ≥80% weak-scaling efficiency.

## Module B — LOB Tensor Analytics on \((\text{symbol}, \text{event}, \text{level})\)
**Goal.** Parallel feature extraction and short-horizon labels for microstructure research.

### Features / Labels
- Order-flow imbalance, queue imbalance, microprice drift, cancel intensity over lookback \(h\) events.
- Labels: mid-price move over {100 ms, 500 ms, 1 s} in event time.

### MPI Layout
- Decompose by symbols × events × levels; halos carry the past \(h\) events.
- Local reductions for sums/counts; global `MPI_Allreduce` for hit-rate, t-stat, Sharpe.

### Validation & Targets
- Purged K-fold with embargo to avoid leakage.
- Execution proxy: passive vs aggressive fills, spread-based slippage.
- Targets: p50 compute ≤ 12 µs/event (C++ path) on commodity CPU; OOS hit-rate > 52% and positive IR after simple costs.

## Common Engine (Both Modules)
- **Halo exchange (per step).** Post `MPI_Irecv` from 6 neighbors → pack + `MPI_Isend` 6 faces (use derived datatypes) → compute interior → `MPI_Waitall` → compute boundary.
- **Collectives.** `MPI_Allreduce` for error norms, Greeks norms, or OOS stats.
- **I/O.** Double-buffer slices with `MPI_File_iread_at_all` to overlap read and compute.

## Low-Latency Programming Checklist
- Data layout: structure-of-arrays; 64 B aligned; contiguous faces.
- CPU locality: pin threads (`taskset`), bind memory (`numactl --membind`).
- Branching: remove unpredictable branches in stencil; fuse loops.
- Prefetch: manual prefetch on face planes; block in cache-sized tiles.
- Build flags: `-O3 -march=native -fno-omit-frame-pointer -DNDEBUG` (keep frame pointer for profiling).
- Debug/perf builds: `-fsanitize=address,undefined` for debug; `-g` for perf/flame graphs.
- Timing: `clock_gettime(CLOCK_MONOTONIC_RAW)`; record p50/p99 per step.
- Optional: persistent MPI requests or `MPI_Neighbor_alltoallw` for regular stencils.

## Linux Terminal Workflow (Examples)
- Build: `cmake -DCMAKE_BUILD_TYPE=Release -S . -B build && cmake --build build -j`
- NUMA + pinning: `numactl --cpubind=0 --membind=0 taskset -c 2-15 mpirun -np 8 ./build/pde_heston ...`
- Microbench + counters: `perf stat -e cycles,instructions,cache-misses mpirun -np 8 ./build/lob_tensor ...`
- Detailed perf: `perf record --call-graph=dwarf -- mpirun -np 8 ./build/pde_heston ...`
- I/O sanity: `fio --name=read --rw=read --bs=1M --size=2G --iodepth=32 --filename=/data/grid.bin`
- System watch: `pidstat -tu 1`; `iostat -xz 1`; `sar -n DEV 1`; `perf top`

## Git Usage (Clean, Reproducible)
- Branching: `main` (stable), `dev`, feature branches (`feat/pde-adi`, `feat/lob-ofi`).
- Commit style: imperative, scoped (e.g., `pde: add ADI sweep with vectorized inner loop`).
- Tags/Releases: `v0.1-pde`, `v0.2-lob`.
- Git LFS for sample datasets.
- Hooks: `pre-commit` running clang-format, clang-tidy, unit tests.
- CI: GitHub Actions matrix (gcc/clang, Debug/Release, MPI vendor) with `ctest`.
- Repro seeds: commit config JSON + random seeds; run with `--config run_X.json`.

## Experiments to Report
- **PDE:** error vs grid \((\Delta S, \Delta v, \Delta t)\); Greeks stability; strong/weak scaling; comm/compute ratio.
- **LOB:** feature latency per event; OOS stats by volatility bucket and spread state; scaling vs symbols/events.
- **Ablations:** halo width, face packing method, derived datatype vs manual pack.

## Deliverables
- Paper (12–18 pages): derivations, schemes, stability proof sketch, scalability plots, finance metrics.
- Code repo: `src/pde/`, `src/lob/`, `mpi/halo.hpp`, `bench/`, `scripts/`.
- CLI tools: `pde_heston --nx ... --ny ... --nz ... --scheme adi`, `lob_tensor --lookback 64 --label 500ms`.
- Repro pack: configs, seeds, small sample data, `RUNME.md`.

## Resume Bullets (Pick 2–3)
- “Implemented 3-D MPI domain decomposition with non-blocking halo exchange; overlapped comm/compute for 7–8× speed-up on 8 ranks.”
- “Solved Heston \((S, v, t)\) PDE with ADI; <1% price error vs reference; computed Δ/Γ/Vega on-grid; proved scheme consistency and stability.”
- “Parallel LOB tensor analytics on \((\text{symbol}, \text{event}, \text{level})\); p50 10–12 µs/event; OOS IR > 0 after costs; leakage-safe via event-time halos.”

## Minimal Timeline
- Week 1–2: halo library, timers, perf baseline.
- Week 3–5: Heston ADI + verification.
- Week 6–7: LOB tensor features + metrics.
- Week 8: scaling studies, paper, cleanup.

---
Academic deliverable showcases low-latency skill, Linux fluency, and disciplined Git for quant contexts.
