<!-- SPDX-License-Identifier: Apache-2.0                       -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com -->
# Session Handoff 002

Written by Claude.ai (PA) at the end of perf session 001.
Date: 2026-11-28 (session ran 2026-11-27 to 2026-11-28)

Session 001 created uarchlabs/ua-perf and its CI, finished A9 (the
operand-pattern catalogue reviewed against pacino's decode RTL), and
moved planning into ua-perf. Jeff then declared the old plan of record
suspect and started a new one. Only sections 1 to 3 of the new plan
exist, as Jeff's draft. The rest of the old POR is not a basis for work.

To restore context, read in order:

1. `planning/PROJECT_STATUS.md` and `planning/PROJECT_CORE.md` in
   uarchlabs/ua-perf.
2. Jeff's current draft of the new POR (sections 1 to 3). It is not
   committed yet; Jeff supplies it.
3. This file.

---

## Working basis for the new plan

Only these are established. Everything in the old POR from its
Architecture section onward (figures, functional model stacks, ISA data,
trace format, correlation, roadmap, task tables A1 to F5) is NOT a basis
unless Jeff re-adopts it.

### From Jeff's draft, sections 1 to 3

- **Terminology:** `ua-perf` is the performance model ("timing model" is
  not used). It runs in trace mode, `ua-perf-trace` (UPT), and execution
  mode, `ua-perf-exe` (UPE). UPT executes only the correct path; UPE
  shows wrong-path effects. `uatf` is the trace file format, emitted by
  `ua-spike`, the functional model derived from Spike. UPT is driven
  from uatf files, UPE from RISC-V ELFs. Instruction representation in
  ua-perf is through aspenapi (AspenAPI, not AspenADL), backed by
  riscv-opcodes.
- **Purpose:** UPT is for rapid iteration over microarchitecture
  variations (design space exploration). UPE validates UPT's predicted
  performance, does RTL correlation and measures wrong-path effects. A
  study is modified parameters, an input set from a prepared library
  and selected metrics, run in UPT or UPE. The driving use case is
  pacino.
- **Decisions:** ua-perf by co-design; uatf for high compression and
  fast file I/O; ua-spike = forked Spike plus a uarchlabs patch stack
  with SimPoint, checkpoint, ROI and warmup features ported;
  instruction access through AspenAPI backed by riscv-opcodes; Sparta
  to bootstrap, later replaced by co-design.

### Agreed in discussion (not yet in the draft)

- **Flow:** benchmark source -> compiler with documented switches -> ELF
  -> ua-spike.
- **ua-spike outputs for one ELF:**
  - Pass 1, one full profiling run: BBVs per interval; a run record
    (instruction count, interval size, ROI bounds, exit code, and the
    provenance of ELF, input and ua-spike commit); whole-run reference
    metrics for validating the regions. No periodic checkpoints: memory
    images make them impractical.
  - SimPoint tool: simulation points and weights.
  - Pass 2, one run that stops after the last region: per region, a
    checkpoint at the warmup start (for UPE) and a uatf holding warmup
    then region, boundary marked (for UPT). Both start at the same
    instruction.
  - Cost: up to two full runs per binary. SimPoint's early-point option
    shortens pass 2 at some accuracy cost, checked against pass 1's
    reference metrics.
  - UPE takes no files from ua-spike: it loads the region checkpoint
    and steps ua-spike live.
- **Figures:** the old architecture figure is withdrawn (wrong, and
  detail where none is needed). Jeff is drawing a replacement, possibly
  UPT and UPE as two parallel columns. The old roadmap figure is not a
  basis either.

### Deferred by Jeff

- **Compiler switch search** is in scope ("until I find the optimal
  switch settings it is a search"). It amounts to renting time on
  high-performance machines; QEMU (its `contrib/plugins/bbv.c` plugin)
  only broadens the search. Notes for when it is taken up: each switch
  set is a new ELF needing its own profiling; comparing binaries needs
  cross-binary regions (Perelman et al., ISPASS 2007: mappable function
  and loop entry points bounding the intervals). Do not raise it until
  Jeff returns to it.

### Open

- How region checkpoints and uatf files feed ua-perf (next topic).
- How RTL correlation is done; per-instruction event files are not
  required.
- Multicore and which mode it runs in.
- The rest of the new POR.

---

## Repository State at End of Session

### uarchlabs/ua-perf (public, Apache-2.0)

- `c2cf56e` submodules; `1ceb184` README, LICENSE, THIRD_PARTY_LICENSES,
  .gitignore, CI (`ci/check-pins.sh`, aspenapi ISA and C++ jobs); CI
  green.
- `730e47a` planning templates; `bb339bf` POR with A9 done (the OLD
  POR; Jeff's new draft is not committed); `e1563ac` pa_handoffs with
  handoff 001; `1a6911a` `perf_check_planning.sh` (md5 of the six
  planning files, handoffs excluded).
- Pins: aspenapi `e6d1ecc`, ua-spike `ca279a6` on
  `patch-stack/ua-spike-2026-11-26-upstream-6e18887`. Moving aspenapi
  to `6df2a1b` can wait (Jeff).

### uarchlabs/aspenapi

- `main` at `6df2a1b`, CI green: A9 review. Read-only CSR writes are a
  variant tagged `csr_write_trap` (trap at access, not decode), fence
  fm=8 resolved as FENCE, vadc/vsbc/vmerge/vfmerge with vd=v0 reserved.
  Catalogue 2,068 entries, 0 review.

### uarchlabs/ua-spike

- `main` at `ca279a6`; snapshot branch above created by Jeff.

### uarchlabs/pacino (read only)

- Checked at `0913cd0`. Decode legality agrees with the catalogue
  except 271 masked vector instructions with vd=v0, which pacino decodes
  as legal (spec, Spike and the catalogue reserve them).

### Project "RISC-V RVA23 Design" (claude.ai)

- `perf_model/uarchlabs_perf_model_POR.md` mirrors ua-perf `bb339bf`.
  Mirror rule: after Jeff confirms a push, the PA overwrites the
  project copy with the committed file. Handoffs are not mirrored.

---

## Deliverables This Session

| File | Content | Status |
| --- | --- | --- |
| `ua-perf_d0_initial.zip` | README, LICENSE, THIRD_PARTY_LICENSES, .gitignore, CI, check-pins.sh | Pushed `1ceb184` |
| `aspenapi_a9_review.zip` | A9 review changes | Pushed `6df2a1b` |
| `pacino_decode_masked_vd_v0.md` | RTL task input: masked vd=v0 must decode illegal | With Jeff for the RTL session; not committed |
| `perf_check_planning.sh` | Planning md5 checks for ua-perf | Pushed `1a6911a` |
| POR files | A9 done; later Jeff's draft with typo fixes | `bb339bf`; draft with Jeff |

---

## How we work (as established)

- Claude may clone, fetch and run git in its own workspace; it never
  modifies anything on GitHub. Repo changes are files or exact commands
  for Jeff, tested first.
- The repo copy of each planning file is the master; Jeff commits.
- Done boxes only after Jeff confirms CI green.
- Jeff decides. The PA takes positions backed by checked facts, answers
  the question asked, and stays inside the scope Jeff set.

---

## Technical debt carried

- aspenapi out-of-bounds read in `updateFieldMasks`
  (`src/aspenapi.cpp` ~285): `opcValue[j]` likely `opcValue[j - f.posLsb]`.
  Not fixed.
- Reserved compressed encodings (`_n0`/`_n2`) not rejected by the
  reference decoder; the catalogue lists them.
- riscv-arch-test not in ua-spike CI (needs Sail); 8 riscv-tests
  targets skipped.
- Stale claude.ai doc copy of the old POR; delete undecided.
- ua-perf POR header in Jeff's draft: `FILE: CLOSED_TECH_DEBT.md`,
  `STATUS: STABLE`.

---

## Next Session (002)

1. Jeff supplies the current POR draft and, if ready, his block
   diagram.
2. Continue the new plan from the open list above, starting with how
   region checkpoints and uatf files feed ua-perf.
3. Do not reintroduce old-POR content or deferred topics unless Jeff
   asks.

---

## Postmortem: PA performance, session 001

Trend log (first entry for the perf project).

| # | Failure | Instance this session |
| --- | --- | --- |
| P1 | Instructions delivered untested | ua-perf creation steps copied from the handoff, not run against the real empty repo; Jeff hit a failure at step 3 |
| P2 | Claims carried unchecked from the old plan | "pacino decode and rename RTL" (no rename RTL exists); "periodic checkpoints"; "timing model"; a mode-agnostic model, which contradicts the definition of UPE |
| P3 | Reasoning inverted or contradicted between answers | Recommended starting E1, then withdrew it; claimed event output defines model boundaries (backwards) |
| P4 | Scope creep and padding | Added compiler switches and mappable points after Jeff deferred them; long option lists where an answer was asked for |
| P5 | Own decisions and implementation detail written into Jeff's text | Sparta and ua-spike internals added to section 1; "UPE's result stands" added as a rule |
| P6 | Careless numbers | POR entry total written as 2,062 (correct 2,068) before a check caught it |
| P7 | Items dropped | E1 omitted from a next-steps list |

Dominant class: P2. The old POR was treated as fact after Jeff
declared it suspect, and memory was used where a check was needed.
Second: P4. Corrective rule for session 002: work only from the
"Working basis" above; before stating a premise, check it against
Jeff's definitions; answer only the question asked.
