<!-- SPDX-License-Identifier: Apache-2.0                       -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com -->
# Session Handoff 003

Written by Claude Code (IA) at the end of perf session 002.
Date: 2026-11-30 (session ran 2026-11-29 to 2026-11-30)

Session 002 built the ua-perf roadmap, ran the uatf trace format work
(two surveys and a draft specification), and then abandoned uatf: the
trace format is STF, through sparcians stf_lib. The roadmap and POR
were updated to match, and the ua-spike tasks were reordered so that
the Condor Spike-STF features are ported first. The next session
starts porting those features onto upstream Spike in ua-spike, using
Condor's tree as the reference.

To restore context, read in order:

1. planning/PROJECT_STATUS.md and planning/PROJECT_CORE.md.
2. CLAUDE.md.
3. planning/ua_perf_roadmap.md (sections 7, 10 and 14).
4. This file.
5. misc/stf_survey.md sections 4 and 10, before writing the STF port
   task file.

---

## What This Session Covered

1. Roadmap. planning/ua_perf_roadmap.md was created from the POR task
   sequence and restructured:
   - task IDs are P_<component>-<NNN>, components ASPEN, SPIKE, FLOW,
     PERF and UPT; P_ marks a ua-perf task (pacino IDs have no
     prefix); a task and its task file share the ID; a, b, c suffixes
     are for fixes after the fact;
   - SimPoint work folded into FLOW (SimPoint is a reference tool);
   - toolchain selection and install added (P_FLOW-003);
   - every component's tasks are now in numeric order; the aspenapi
     and ua-spike specifications are written after the implementation
     tasks (P_ASPEN-008, P_SPIKE-008).
2. uatf. Surveys P_UATF-01 (STF from source), P_UATF-01a (four
   corrections) and P_UATF-02 (other formats, and stf_spec v1.7
   against stf_lib), then the draft specification P_UATF-003.
   A DE review found the spec covered STF's records but not its
   features. Region and filtered tracing (count- and macro-delimited
   regions, privilege and process filters, state dumps at region
   starts) breaks the reader state that every estimated uatf gain
   depended on, and the cost of restoring that state was in no
   estimate. The benefit estimates were judged untrustworthy and uatf
   was abandoned.
3. Planning updates for STF: roadmap, POR, PROJECT_STATUS (Abandoned
   Work), CLOSED_TECH_DEBT (TD-01), PROJECT_CORE, CLAUDE.md, and
   perf_check_planning.sh (which now also checks CLAUDE.md).

---

## Decisions Made This Session

### Trace format

- The trace format is STF, read and written with sparcians stf_lib
  (reference clone ext/stf_lib at da90b0d). uatf was abandoned on
  2026-11-30; its task IDs and milestones M1, M2 are not reused.
- The uatf task files are kept and marked abandoned: prompts/
  P_UATF-01.md, P_UATF-01a.md, P_UATF-02.md, P_UATF-003.md. The STF
  survey is kept as the STF reference, renamed misc/stf_survey.md.
- TD-01 (uatf wrong-path record kind) closed without a fix. UPT stays
  correct path only; wrong-path effects are studied in UPE.

### ua-spike

- ua-spike's STF writer ports Condor's stf_tracer.h and stf_handler.h
  on stf_lib, hooked into the execute loop as Condor does. Whether the
  writer later moves onto the library-mode instruction record is
  decided in P_SPIKE-006.
- The Condor ports come first, as one related set, onto latest
  upstream Spike:

```
P_SPIKE-003  BBV, ROI and warmup port       Needs P_SPIKE-002 (done)
P_SPIKE-004  STF writer port                Needs P_SPIKE-003
P_SPIKE-005  Checkpoint port                Needs P_SPIKE-003
P_SPIKE-006  Library-mode API               Needs P_SPIKE-005
P_SPIKE-007  Checkpoint gaps                Needs P_SPIKE-005
P_SPIKE-008  ua-spike specification         Needs P_SPIKE-004, -006, -007
```

- The STF port must not reproduce Condor's defects: its output equals
  Condor's Spike-STF on the same workload except the corrections the
  DE approves, each covered by a test (items below).

### Other

- The POR is deprecated and renamed
  planning/uarchlabs_perf_model_POR_deprecated.md: reference only, not
  updated. planning/ua_perf_roadmap.md is the plan. "POR, <section>"
  below refers to the deprecated file.
- Workloads (roadmap section 14): riscv-tests benchmarks (scalar and
  vector), four RVV kernels, Dhrystone, CoreMark, CoreMark-PRO; bare
  metal with no proxy kernel, only the C library functions needed;
  -O3; -march an explicit RVA23S64 extension list.
- Interim cross-compiler: Embecosm 20250309 in /usr/local (GCC 15.0.1
  and clang 21, prefix riscv32-unknown-elf-, multilib, rv64 through
  -mabi=lp64d; it rejects -march=rva23s64 and -march=rva23u64). /tools
  (GCC 12) is legacy. P_FLOW-003 makes the final choice.

---

## Items to Address in the STF Port (P_SPIKE-004)

Each item needs a DE decision, fix or keep, recorded in the task file
before it runs. Source references are to Condor's tree,
condor:riscv/stf_tracer.h unless noted, on ua-spike branch
origin/vendor/condor-devel (23ac1a9). Read it with git show; do not
check it out. Detail: misc/stf_survey.md 4.1, 4.3 and 10.

### A. Wrong data (recommendation: fix)

1. Register typing. emit_register_records (676-688) sets the type
   from bit 0 of Spike's log key: FLOATING_POINT if set, INTEGER
   otherwise. Spike's key is (reg << 4) | type, with type 0 x, 1 f,
   2 v, 3 vstatus marker, 4 CSR (Spike's own printer switches on
   key & 0xf, riscv/execute.cc 92-112). Results:
   - CSR writes, including vl, vtype and vstart, appear as INTEGER
     registers numbered by CSR address (0xc20 is "x3104"). The code's
     own comment says CSRs are not traced.
   - The vstatus marker appears as a write of 0 to f0.
   - Values are r.second.v[0], 64 bits only.
   Fix: switch on key & 0xf as Spike does. x and f unchanged; skip the
   vstatus marker; CSR either skipped (the comment's intent) or written
   as a CSR-type record in stf_lib's register numbering (DE choice).
2. Vector register writes. Type 2 also becomes INTEGER, with value 0:
   Spike's log entry holds no vector data. Fix: a VECTOR record with
   VLEN bits read from the vector register file (VU.elt(rd, 0)), as
   Spike's commit-log printer does. Needs item 3.

### B. Missing information (DE choice)

3. No VLEN_CONFIG header record (778, marked TODO). A reader cannot
   interpret vector records without VLEN.
4. The register state dump at a region start (record_machine_state,
   693-734) has X and F only, and only with register records on; no
   vector state (730-732).
5. Fake opcode 0x0000 (INST_OPCODE16), written as the "instruction"
   of an interrupt, fetch fault or illegal instruction (480-492).
   - Fetch fault: no encoding exists; a placeholder is reasonable.
   - Interrupt: adds an instruction that never executed; counts are
     off by one per interrupt.
   - Illegal instruction: the real encoding is known and replaced.
   Existing STF consumers may rely on this convention; check before
   changing it.

### C. Choices, not defects (recommendation: keep)

6. No source-operand records; only destinations. A performance model
   gets source registers by decoding.
7. Trap EVENT content written as {0}: tval is not carried.
8. No MODE_CHANGE events; xRET privilege changes are not recorded.
9. No ISA_EXTENDED record.
10. A page-crossing scalar store is logged in pieces of at most 8
    bytes (condor:riscv/mmu.cc 420-426).

### D. Port mechanics to settle

11. How ua-spike builds against stf_lib: ext/stf_lib in ua-perf is a
    gitignored reference clone, not a dependency. Check how Condor's
    tree fetches and builds it (CMake; Boost was noted as an STF
    dependency) and choose a pin.
12. The oracle: building Condor's tree from vendor/condor-devel to
    produce reference traces, BBVs and ROI counts.
13. Compliance CI (P_SPIKE-002) must still pass with tracing compiled
    in and off.
14. Licensing (POR, Licensing): ported Condor files get a change
    notice and a THIRD_PARTY_LICENSES credit; bb_tracer.cc/.h license
    (assumed BSD-3) still to be confirmed with Condor.
15. Condor's BBV, ROI and warmup code reads its counters from
    StfHandler (POR, Functional model work). P_SPIKE-003 builds a
    neutral counter object; P_SPIKE-004 uses the same object.

---

## Technical Debt Status After This Session

Closed this session:
  TD-01 -- uatf correct-path and wrong-path inclusion (uatf abandoned)

Still open (PROJECT_STATUS.md): none in Technical Debt.

Minor items, no debt numbers:
  - Location of the existing STF traces in the tree (built with the
    /tools compiler) is unknown.
  - prompts/P_FLOW-004.md (RVV kernels) is parked; it must be widened
    to the full workload set before it runs.
  - Task header field "Resume sha" holds a session UUID; cleanup
    belongs to another effort.
  - tools/validate_and_extract.py has no task ID format check.
  - .claude/commands/cntx.md uses UATF-01 as its example ID.
  - perf_check_planning.sh line 26 is 81 columns.
  - misc/uatf_survey.md (abandoned) still describes uatf; left as
    record.

---

## Files Modified This Session

  planning/ua_perf_roadmap.md
    -- created; restructured; uatf removed; tasks in numeric order;
       ua-spike Condor ports first
  planning/uarchlabs_perf_model_POR.md, renamed
  planning/uarchlabs_perf_model_POR_deprecated.md
    -- STF replaces uatf; workstream C dropped; B6 STF writer port
       after B2; licensing; header FILE field fixed; then deprecated:
       reference only, not updated; the roadmap is the plan
  planning/PROJECT_STATUS.md
    -- Abandoned Work section; TD-01 removed
  planning/CLOSED_TECH_DEBT.md
    -- TD-01 closed
  planning/PROJECT_CORE.md, CLAUDE.md
    -- UPT driven from STF; ext/stf_lib replaces ext/ua-tf
  perf_check_planning.sh
    -- md5 prefixes; CLAUDE.md added
  misc/stf_survey.md (renamed from misc/uatf_survey_stf.md),
  misc/uatf_survey.md
    -- P_UATF-01/01a and P_UATF-02 outputs
  .gitignore
    -- ignores .claude/settings.local.json (local web access for the
       survey sessions)

Commits: 89ae3f5, a745fa7, e5c176f, 93a8be5. Uncommitted at the time
of writing: the ua-spike reorder in the roadmap and POR, the check
script, and this file.

---

## Next Session (003)

1. Write prompts/P_SPIKE-003.md (BBV, ROI and warmup port onto a
   neutral counter object, oracle Condor's build) and run it.
2. Decide items 1-15 above, then write prompts/P_SPIKE-004.md (STF
   writer port) and run it after P_SPIKE-003.
3. Tasks that can run alongside, with no open needs: P_FLOW-001 (flow
   sketch), P_FLOW-003 (toolchain), P_ASPEN-005 (scalar layer data).
4. Stay on the ua-spike ports. Do not reopen the trace format.

---

## Prompt Files Created This Session

  prompts/P_UATF-01.md   -- done; abandoned (STF survey)
  prompts/P_UATF-01a.md  -- done; abandoned (survey corrections)
  prompts/P_UATF-02.md   -- done; abandoned (other formats survey)
  prompts/P_UATF-003.md  -- done; abandoned (uatf spec draft)
  prompts/P_FLOW-004.md  -- parked (RVV kernels; to be widened)

---

## Postmortem: IA performance, session 002

I1  Requirement framed too narrowly. P_UATF-003 asked for STF's
    content (records), not its features. Region and filtered tracing
    was never a requirement, so the spec missed it.
I2  Reviews anchored on the task's framing. Two console reviews of
    P_UATF-003 checked the same records-only scope and missed I1.
I3  Unchecked claims. Confirmed P_UATF-01's wrong vl/vtype claim;
    claimed the STF spec was never read (P_UATF-02 had read it);
    called nine Spike-STF behaviours "defects" when two are.
I4  Drift from the goal. Flow and workload side work proposed while
    the trace format had no spec.
I5  Estimates presented as support. Size estimates stacked on assumed
    hit rates and ratios were reported as meeting the threshold.

Corrective rule for session 003: when a task replaces or ports
something, list its features from the source before writing the task;
check every claim against source before stating it; answer the
question asked.
