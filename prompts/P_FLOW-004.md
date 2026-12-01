<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
=============================================================
# Task Header
=============================================================
:: HEADER:START ::

| Field        | Value                   | Notes                    |
|--------------|-------------------------|--------------------------|
| Task ID      | P_FLOW-004              |                          |
| Date         | 2026.11.30              |                          |
| Module       | workloads               |                          |
| Run time     |                         |                          |
| Ctx %        |                         |                          |
| Model        |                         |                          |
| Resume sha   |                         |                          |
| PA session   | 001                     |                          |

Task:   [ ] experiment  [x] implementation  [ ] debug
        [ ] cleanup     [ ] testbench       [ ] verification
Mode:   [x] automated   [ ] manual          [ ] interactive
Status: [ ] in-progress [ ] complete        [ ] abandoned

# Task Overview

Roadmap P_FLOW-004, workload set build. Parked: this file covers only the
vector kernels and must be widened to the full workload set (roadmap
section 14) before it runs. riscv-tests has four RVV benchmarks
(vec-memcpy, vec-daxpy, vec-sgemm, vec-strcmp), which cover only
unit-stride and fault-only-first memory accesses. This task writes four
small bare-metal RVV kernels that cover strided, indexed, segment and
masked accesses, built and run the same way as the riscv-tests
benchmarks. They join the initial workload set.

:: HEADER:END ::

=============================================================
:: DISCUSSION:START ::
=============================================================

# Results Discussion

## Claude.code Console Output

## My Assessment

## Claude.ai Assessment

## Follow-on Actions
- [ ] As needed document here

## CLAUDE.md Updates
Nothing required

## Other Planning File Updates
Nothing required

:: DISCUSSION:END ::

=============================================================
:: PROMPT:START ::
=============================================================

## Task ID
P_FLOW-004

## Context Loaded

## Context Comments
No repo files are needed as context. The model for these kernels is the
riscv-tests benchmarks directory at commit
1b3f8bd665d79e5985753a558dae4e3718e2edc8 (2026-11-24), the commit
ua-spike CI pins (ext/ua-spike/ua/ci/build-riscv-tests.sh). Read
benchmarks/Makefile, benchmarks/common/ (crt.S, syscalls.c, test.ld,
util.h) and benchmarks/vec-daxpy/ at that commit before writing
anything. Clone it into a scratch directory outside this repo.

## Hypothesis

Four kernels of a few hundred lines in total, written in the riscv-tests
benchmark style, give the initial workload set coverage of every RVV
memory access class that the existing riscv-tests vector benchmarks
lack, with runs long enough to measure trace size and speed.

## Background

ua-perf is the uarchlabs RISC-V RVA23S64 performance model. The initial
workload set (roadmap section 14) feeds the region library (P_FLOW-007)
and trace measurements. It is chosen for diversity of trace content,
not for benchmark coverage. Vector
memory accesses are the hardest trace content: one instruction can touch
many unrelated element addresses. Strided, indexed and segment accesses
and masked memory operations are not covered by any current candidate
workload.

## Binding Previous Decisions

- The target ISA is RVA23S64, which includes the V extension with
  VLEN >= 128.
- Kernels are bare-metal programs built against riscv-tests
  benchmarks/common at commit 1b3f8bd, run on Spike with no proxy
  kernel, exactly as the riscv-tests vec-* benchmarks are.

## Specific Requirements

1. Kernels. Write four kernels. Each is a vector loop in hand-written
   RVV 1.0 assembly (a .S file) called from a C driver, as vec-daxpy
   is. Do not use RVV intrinsics or auto-vectorization: the exact
   instruction mix must not depend on the compiler. Each kernel must
   contain at least the listed instructions:

   - vec-transpose (strided): matrix transpose of 32-bit elements using
     vlse32.v and vsse32.v, plus a 64-bit column walk using vlse64.v,
     so the loop changes SEW with vsetvli.
   - vec-spmv (indexed): sparse matrix-vector multiply, CSR format,
     64-bit values, using vluxei32.v to gather x[col]; followed by a
     permutation scatter y[perm[i]] = v[i] using vsuxei32.v and
     vsoxei32.v.
   - vec-deinterleave (segment): RGB 8-bit pixels to planar and back
     using vlseg3e8.v and vsseg3e8.v; complex 32-bit float multiply
     using vlseg2e32.v and vsseg2e32.v.
   - vec-masked (masked): conditional update (clamp or ReLU) with a
     compare producing v0 and masked loads and stores (v0.t), using
     both mask-undisturbed (mu) and mask-agnostic (ma) policies, and a
     mask load and store of a bitmap with vlm.v and vsm.v.

   At least one kernel uses LMUL greater than 1 for its memory
   operations.

2. VLEN-agnostic. Every loop strip-mines with vsetvli and must be
   correct for any VLEN from 128 to 1024. Verify at VLEN 128 and 512.

3. Self-checking. Each kernel compares its result with a reference
   result in its dataset header and returns nonzero on mismatch, as
   the riscv-tests benchmarks do (verify, setStats). A dataset is
   generated by a script in the kernel's directory, in Python 3 with
   no packages beyond the standard library, with a fixed seed.

4. Two sizes. Each kernel builds at two sizes selected by a make
   variable:
   - small: runs in under 1 M dynamic instructions, for correctness.
   - large: 100 M to 500 M dynamic instructions, for trace
     measurement. Reach this by repeating the kernel over its dataset
     (an iteration count), not by an oversized dataset; keep each
     binary under 16 MB.
   Report the dynamic instruction count of each kernel at each size
   from the minstret value setStats prints.

5. Build. A Makefile in workloads/vec/ builds all four kernels at both
   sizes against the riscv-tests benchmarks/common directory, whose
   path is a make variable (no default inside this repo). The compiler
   prefix is a make variable. Build with -O3 and -march set to an
   explicit RVA23S64 extension list; GCC has no profile switch. List
   any RVA23S64 extension the compiler does not accept. Otherwise use
   the riscv-tests benchmarks Makefile flags. Builds must complete
   with no warnings.

6. Toolchain. Build with GCC from the Embecosm toolchain installed at
   /usr/local/riscv-embecosm-embedded-ubuntu2204-20250309 (GCC 15.0.1).
   It is a multilib toolchain whose tools carry the prefix
   riscv32-unknown-elf- for both XLENs; build with -mabi=lp64d and
   the -march of requirement 5. The install path is the default of a
   make variable. Do not use the toolchain under /tools; it is legacy.
   Do not install anything.

7. Run. Run every kernel at both sizes on Spike with
   --isa=rv64gcv_zvl128b and --isa=rv64gcv_zvl512b (or the equivalent
   --varch option if that Spike version requires it). Use ua-spike from
   ext/ua-spike, built out of tree into a scratch directory outside
   this repo, and record the commit. If a Spike binary is already
   built, it may be used; record its path and commit.

8. Coverage check. For each kernel, list the RVV memory instructions in
   its disassembly (objdump), with counts, and confirm every
   instruction required by requirement 1 is present.

9. README. workloads/vec/README.md: what each kernel covers, how to
   build and run it, the dynamic instruction counts, and the riscv-tests
   commit it builds against.

## Constraints

- Do not copy riscv-tests files into this repo. Build against an
  external checkout given by path.
- Do not modify anything under ext/. Do not build inside ext/.
- Do not generate STF or any other traces; that is P_UATF-007 and P_FLOW-006.
- Do not write to planning/, pa_handoffs/, templates/ or CLAUDE.md.
- Do not commit. The DE commits.
- No build products in the repo: add a .gitignore in workloads/vec/
  for them.
- ASCII only, 80-column lines, in every file written, including
  comments.
- SPDX header (Apache-2.0, as in this file) on every source file.
- Use "performance model", not "timing model".

## Deliverables

1. workloads/vec/ containing the Makefile, .gitignore, README.md and
   one directory per kernel (vec-transpose, vec-spmv, vec-deinterleave,
   vec-masked), each with its .S kernel, C driver, dataset generator
   and generated dataset headers for both sizes.

2. The RESULTS block of this task file (prompts/P_FLOW-004.md) filled in
   per the template. "Test Case Results" gives, per kernel, pass or fail
   at each VLEN and size, the dynamic instruction count at each size,
   and the coverage check result. Leave the HEADER and DISCUSSION
   blocks unchanged.

:: PROMPT:END ::

=============================================================
:: RESULTS:START ::
=============================================================

## Summary
RESULTS NOT YET WRITTEN -- replace this line when filling in.

## Test Matrix (testbench sessions only, omit otherwise)
Not applicable: workload task.

## What was delivered

## Test Case Results

## Assumptions made not explicit in the prompt

## Decisions made not explicit in the prompt

## RVA23 compliance risks and gaps noticed

## Deferred Work

## Other Notes

## Files Modified
- List every file changed, one file per line, as a bullet.
- No prose. File paths only. Example:
- workloads/vec/Makefile

:: RESULTS:END ::

=============================================================
:: CONTEXT:START ::
=============================================================

:: CONTEXT:END ::
