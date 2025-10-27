# CS633 Group06 — Local/Global Extrema Finder (MPI 3D Grid)

This project scans a large 3D grid of numbers over multiple time steps and, for each time step, computes:

- The number of local minima and local maxima in the grid (6‑neighbourhood).
- The global minimum and global maximum values.

It uses MPI to split the 3D domain among processes, exchange halo regions (ghost cells), and aggregate results.

## TL;DR (Explain Like I’m New To MPI)

- Think of a giant 3D box of numbers (size `NX × NY × NZ`) that changes over time (`NC` steps`).
- We cut this big box into smaller sub‑boxes and give each sub‑box to a separate process (worker).
- Each sub‑box has a one‑cell “ghost layer” around it so the worker can safely check neighbour values at the borders.
- At every time step we:
  1) Exchange the border faces with neighbouring processes to fill the ghost layer.
  2) Count local minima/maxima and track global min/max inside each sub‑box.
  3) Reduce all local results to rank 0 to get the final totals per time step.

## Key Concepts

- Process Grid `(PX, PY, PZ)`: how processes are arranged in a 3D grid. Rank → `(proc_x, proc_y, proc_z)` and back is handled by helper functions.
- Non‑divisible sizes: works even if `NX % PX`, `NY % PY`, or `NZ % PZ` are not zero. Some processes get one extra cell in a dimension.
- Ghost Cells: one‑cell‑thick halos around every sub‑box; initialized to `FLT_MAX` to avoid false minima/maxima. Halos are refreshed via non‑blocking sends/receives.
- Derived MPI Datatypes: `x_slice`, `y_slice`, and `z_slice` describe a whole face so we can exchange it in one call without manual loops.
- Non‑blocking Communication: `MPI_Isend`/`MPI_Irecv` to overlap communication (halo exchange) with computation (interior cells). Then `MPI_Waitall` before computing borders.
- Parallel I/O (optional): for large inputs, MPI_File collective reads can be faster; otherwise rank 0 reads and scatters (`MPI_Scatterv`). A small heuristic chooses.
- Local vs Global:
  - Local extrema: a cell is strictly smaller/larger than all 6 axis‑aligned neighbours.
  - Global extrema: the minimum/maximum value across the whole grid (reduced from local candidates).

## Build & Run

- Build: `mpicc -O3 -o src.x src.c`
- Run: `mpirun -np (PX*PY*PZ) ./src.x dataset.bin PX PY PZ NX NY NZ NC output.txt`

Example:

```
mpirun -np 8 ./src.x data.bin 2 2 2 128 128 128 4 out.txt
```

Input format: a binary file of `NX*NY*NZ*NC` floats (layout consistent with course dataset). See code for read logic.

Output format (three lines):

1) `(minCount_t0, maxCount_t0), (minCount_t1, maxCount_t1), ...`
2) `(globalMin_t0, globalMax_t0), (globalMin_t1, globalMax_t1), ...`
3) `maxReadTime, maxComputeTime, maxTotalTime` (max across ranks)

## File Tour

- `src.c` — main program with heavy inline comments:
  - `choose_io_method()` — picks sequential vs parallel I/O using a simple heuristic.
  - `init_all()` — builds MPI datatypes for faces, initializes ghost cells, allocates local arrays.
  - `isLocalMinimum()` / `isLocalMaximum()` — neighbour checks that skip ghosts.
  - `findLocalExtrema()` — computes interior while halos are in flight.
  - `UpdateLocalExtrema()` — computes border cells after `MPI_Waitall`.
  - `UpdateLocalExtremaSingleLoop()` — 1D slab case (no interior), handles all cells at once.
  - `read_parallel()` — MPI‑IO path; `Scatterv` path used when the heuristic prefers sequential I/O.
  - `write_to_file()` — prints results as specified.

## Performance Tips

- Increase `PX/PY/PZ` to balance sub‑box shapes (avoid very thin slabs).
- Prefer parallel I/O for large files and when each process gets a decent chunk (heuristic already tries this).
- Keep `-O3` and consider `-march=native` if available.

## Common Pitfalls

- Mismatch between `(PX*PY*PZ)` and the number of MPI ranks — must match or the code aborts.
- Very small local dimensions: the code switches to a single‑loop path when any of `local_nx/ny/nz == 1`.
- Input layout differences: if your dataset layout differs, adjust the read/scatter logic accordingly.

## Why the Ghost Layer is FLT_MAX

We initialize every ghost cell to `FLT_MAX`. Since local minima check `value >= neighbour → not minimum`, any comparison with `FLT_MAX` never incorrectly marks a border cell as a minimum (and the symmetric logic prevents false maxima). After halo exchange, real neighbour values overwrite these ghosts.

---

Course work — use for study, not production. Adjust as needed for your assignment.
