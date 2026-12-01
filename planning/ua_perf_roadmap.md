<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
# ua-perf Roadmap
```
 FILE:    ua_perf_roadmap.md
 SOURCE:  various
 STATUS:  DRAFT
 UPDATED: 2026-11-30
 CONTACT: Jeff Nye
```

## 1. Purpose

This document is the development plan for ua-perf and the uarchlabs
components it depends on, and the record of progress against that plan.
It lists tasks in the order they are to be done. Each task is sized to be
handed to the IA as one task file.

This document holds milestones, tasks, status and decisions. It does not
hold rationale or implementation detail; those belong in the component
specification (planning) files.

The former plan of record, planning/uarchlabs_perf_model_POR_deprecated.md
(the POR), is deprecated as of 2026-11-30 and kept for reference only;
it is not updated. This document is the plan. "POR: <section>" and the
POR step IDs in "Was" refer to that file; material from it is taken
into this document or a component specification when needed.

Unforked third-party components are reference only and are not developed
under this plan. Forked and uarchlabs components have their tasks here.

The driving testcase is uarchlabs pacino (FIXME: url).

## 2. Terminology

- ua-perf: the uarchlabs RISC-V RVA23S64 performance model.
- UPT, ua-perf-trace: ua-perf driven from STF files. Correct path only.
- UPE, ua-perf-exe: ua-perf driven from RISC-V ELFs through ua-spike in
  library mode. Shows wrong-path effects.
- Correct path: the instructions the program architecturally retires.
- Wrong path: instructions fetched and executed after a mispredicted
  branch or jump and later flushed. They never retire.
- STF: the sparcians trace format (stf_lib), written by ua-spike, read
  by ua-perf.
- Study: a parameter set, a trace (or region) set from the workload
  library, and a metric selection, run on UPT or UPE.

## 3. Components

| Name           | Kind      | Role                                        |
|----------------|-----------|---------------------------------------------|
| ua-perf        | uarchlabs | The performance model, UPT and UPE          |
| ua-spike       | fork      | Spike plus BBV, checkpoints, library mode,  |
|                |           | STF writer                                  |
| aspenapi       | uarchlabs | ISA data access: riscv-opcodes plus layer,  |
|                |           | generators, run-time C++ API                |
| Spike          | reference | Golden execution model (riscv-isa-sim)      |
| stf_lib        | reference | STF trace reader and writer (sparcians)     |
| riscv-opcodes  | reference | Golden encodings, pinned by aspenapi        |
| UDB            | reference | Profile and CSR detail, used selectively    |
| map/Sparta     | reference | Modeling framework: clocking, stats, params |
| SimPoint       | reference | Representative region selection from BBVs   |
| riscv-tests    | reference | ISA tests used by ua-spike compliance CI    |
| cross-compiler | reference | riscv-embecosm-embedded-ubuntu2204-20250309 |
|                |           | in /usr/local (interim, until P_FLOW-003);  |
|                |           | /tools is legacy; existing STF traces in    |
|                |           | the tree were built with it                 |
| pacino         | uarchlabs | RTL target for correlation                  |

FIXME: urls for each component.

## 4. Flow

The end-to-end flow (workload to study results) is defined by P_FLOW-001
(sketch) and P_FLOW-002 (full definition). This section is filled in by
P_FLOW-002.

## 5. Conventions

- Tasks are done in the order listed. "Needs" names the tasks that must be
  complete first; tasks whose needs are met may run in parallel.
- IDs are P_<component>-<NNN>, with components ASPEN, SPIKE, FLOW,
  PERF and UPT. P_ marks a ua-perf task. IDs are never reused. "Was"
  gives the POR step ID where one existed.
- A task and its task file share the ID: prompts/<ID>.md. A fix made
  after the fact adds a, b or c (P_FLOW-001a).
- Each task has a check box: [ ] open, [x] done, [-] dropped.
- Scope says what a task delivers, not how. How is in the component
  specification file and the task file.
- "Record" holds the completion date, the commit sha and the task file.
  Detail (counts, findings, follow-ons) stays in the task file.
- Recurring work is in section 13 and has no check box.
- A milestone is checked when its gate passes, not when its tasks are
  done.

## 6. Milestones

M1 and M2 were removed (section 8).

### [ ] M3  ISA data for UPT
- Tasks:   P_ASPEN-005, P_ASPEN-006, P_ASPEN-007, P_ASPEN-008
- Gate:    The generated decoder covers every RVA23S64 encoding and agrees
           with the reference evaluator in CI.

### [ ] M4  ua-spike writes STF
- Tasks:   P_SPIKE-003, P_SPIKE-004, P_SPIKE-005, P_SPIKE-006, P_SPIKE-007,
           P_SPIKE-008
- Gate:    ua-spike writes STF equal to Condor's Spike-STF on the same
           workload except the DE-approved corrections; BBVs and
           checkpoint restores match Condor's build.

### [ ] M5  Region library
- Tasks:   P_FLOW-001, P_FLOW-002, P_FLOW-003, P_FLOW-004, P_FLOW-005,
           P_FLOW-006, P_FLOW-007
- Gate:    A weighted STF region library for the initial workloads,
           rebuilt from scratch by script.

### [ ] M6  UPT first results
- Tasks:   P_PERF-001, P_UPT-001, P_UPT-002
- Gate:    UPT runs the region library and reports SimPoint-weighted IPC
           per workload; a subset runs in CI.

Not in a milestone: P_ASPEN-009, P_ASPEN-010.

## 7. Index

| #  | ID          | Name                                       | Status |
|----|-------------|--------------------------------------------|--------|
| 1  | P_ASPEN-001 | Create aspenapi repo                       | [x]    |
| 2  | P_ASPEN-002 | Layer schema v1                            | [x]    |
| 3  | P_ASPEN-003 | Python library and merged database         | [x]    |
| 4  | P_ASPEN-004 | Operand-pattern catalogue                  | [x]    |
| 5  | P_ASPEN-005 | RVA23S64 scalar and privileged layer data  | [ ]    |
| 6  | P_ASPEN-006 | Model generator and run-time C++ API       | [ ]    |
| 7  | P_ASPEN-007 | Vector layer data                          | [ ]    |
| 8  | P_ASPEN-008 | aspenapi specification                     | [ ]    |
| 9  | P_SPIKE-001 | Create ua-spike repo                       | [x]    |
| 10 | P_SPIKE-002 | Compliance CI                              | [x]    |
| 11 | P_SPIKE-003 | BBV, ROI and warmup port                   | [ ]    |
| 12 | P_SPIKE-004 | STF writer port                            | [ ]    |
| 13 | P_SPIKE-005 | Checkpoint port                            | [ ]    |
| 14 | P_SPIKE-006 | Library-mode API                           | [ ]    |
| 15 | P_SPIKE-007 | Checkpoint gaps                            | [ ]    |
| 16 | P_SPIKE-008 | ua-spike specification                     | [ ]    |
| 17 | P_FLOW-001  | Flow sketch                                | [ ]    |
| 18 | P_FLOW-002  | Flow definition                            | [ ]    |
| 19 | P_FLOW-003  | Toolchain selection and install            | [ ]    |
| 20 | P_FLOW-004  | Workload set build                         | [ ]    |
| 21 | P_FLOW-005  | SimPoint tool integration                  | [ ]    |
| 22 | P_FLOW-006  | Region flow on one workload                | [ ]    |
| 23 | P_FLOW-007  | Initial workload library                   | [ ]    |
| 24 | P_PERF-001  | ua-perf specification                      | [ ]    |
| 25 | P_UPT-001   | UPT skeleton                               | [ ]    |
| 26 | P_UPT-002   | UPT in-order baseline and reports          | [ ]    |
| 27 | P_ASPEN-009 | pacino decode generator                    | [ ]    |
| 28 | P_ASPEN-010 | Custom-instruction path                    | [ ]    |

## 8. Trace format

The trace format is STF, read and written with sparcians stf_lib. uatf
was abandoned on 2026-11-30: tasks P_UATF-001 to P_UATF-010 and
milestones M1 and M2 were removed, and their IDs are not reused.
Their task files are kept, marked abandoned (PROJECT_STATUS.md,
Abandoned Work). The STF survey is kept as the STF reference:
misc/stf_survey.md.

## 9. aspenapi

ISA data for ua-perf and pacino, backed by riscv-opcodes. Specification:
P_ASPEN-008 output.

### [x] P_ASPEN-001  Create aspenapi repo
- Scope:   Create uarchlabs/aspenapi from the Aspen data structures and
           API.
- Output:  Repo with CI.
- Needs:   --
- Was:     A1
- Record:  2026-11-21, CI green (POR history v2)

### [x] P_ASPEN-002  Layer schema v1
- Scope:   Schema for the microarchitecture layer over riscv-opcodes.
- Output:  Schema, ID registry and validator.
- Needs:   P_ASPEN-001
- Was:     A2
- Record:  2026-11-25, CI green (POR history v3)

### [x] P_ASPEN-003  Python library and merged database
- Scope:   Merge pinned riscv-opcodes with the layer into one instruction
           database covering RVA23S64.
- Output:  Merged instruction database with tests.
- Needs:   P_ASPEN-002
- Was:     A3
- Record:  2026-11-26, CI green (POR history v4)

### [x] P_ASPEN-004  Operand-pattern catalogue
- Scope:   Catalogue of the operand patterns of every RVA23S64
           instruction, reviewed against the spec, Spike and pacino.
- Output:  Reviewed catalogue encoded as layer variants.
- Needs:   P_ASPEN-003
- Was:     A9
- Record:  2026-11-27, aspenapi 6df2a1b (POR history v5). Follow-on:
           271 masked vector vd = v0 cases handed to pacino RTL work,
           needed by P_ASPEN-009.

### [ ] P_ASPEN-005  RVA23S64 scalar and privileged layer data
- Scope:   Layer data for the RVA23S64 scalar and privileged extensions.
- Output:  Scalar layer complete, CI green.
- Needs:   P_ASPEN-004
- Was:     A4
- Record:

### [ ] P_ASPEN-006  Model generator and run-time C++ API
- Scope:   Generated decoder and run-time C++ API for ua-perf.
- Output:  Decoder and API usable by P_UPT-001; CI check against the
           reference evaluator.
- Needs:   P_ASPEN-005
- Was:     A5
- Record:

### [ ] P_ASPEN-007  Vector layer data
- Scope:   Layer data for the RVA23S64 vector extensions.
- Output:  Full RVA23S64 coverage, CI green.
- Needs:   P_ASPEN-006
- Was:     A7
- Record:

### [ ] P_ASPEN-008  aspenapi specification
- Scope:   Specification of aspenapi as built through P_ASPEN-007, and
           as planned for P_ASPEN-009 and P_ASPEN-010: data sources,
           layer, library, generators, run-time API, CI checks. Written
           from POR: ISA data and the aspenapi repo.
- Output:  planning/aspenapi_spec.md (DE approval required).
- Needs:   P_ASPEN-007
- Was:     (new)
- Record:

### [ ] P_ASPEN-009  pacino decode generator
- Scope:   Generated SystemVerilog decode tables for pacino.
- Output:  ua-perf and pacino decode tables agree, checked in CI.
- Needs:   P_ASPEN-006, P_ASPEN-004 follow-on resolved in pacino
- Was:     A6
- Record:

### [ ] P_ASPEN-010  Custom-instruction path
- Scope:   Path for adding a custom instruction to ua-spike, aspenapi and
           pacino.
- Output:  One custom instruction flows to ua-spike, ua-perf and pacino.
- Needs:   P_ASPEN-006, P_SPIKE-001
- Was:     A8
- Record:

## 10. ua-spike

Upstream Spike plus a uarchlabs patch stack. Specification: P_SPIKE-008
output.

### [x] P_SPIKE-001  Create ua-spike repo
- Scope:   Create uarchlabs/ua-spike from upstream Spike.
- Output:  Repo builds, CI passes.
- Needs:   --
- Was:     B1
- Record:  2026-11-26, CI green (POR history v4)

### [x] P_SPIKE-002  Compliance CI
- Scope:   CI that checks ua-spike against stock upstream Spike on every
           push.
- Output:  Compliance guard, 371 tests.
- Needs:   P_SPIKE-001
- Was:     B9
- Record:  2026-11-26, CI green (POR history v4)

### [ ] P_SPIKE-003  BBV, ROI and warmup port
- Scope:   Port Condor's BBV generation, ROI and warmup features onto a
           neutral instruction counter object that the STF port
           (P_SPIKE-004) also uses.
- Output:  BBVs and ROI counts match Condor's build on reference
           workloads.
- Needs:   P_SPIKE-002
- Was:     B2
- Record:

### [ ] P_SPIKE-004  STF writer port
- Scope:   Port Condor's STF trace generation (stf_tracer.h,
           stf_handler.h) onto ua-spike on stf_lib, hooked into the
           execute loop as Condor does, for whole runs and for regions.
           Condor's output defects are corrected where the DE decides
           (perf_session_handoff-003.md).
- Output:  STF equal to Condor's Spike-STF on the same workload except
           the DE-approved corrections, each covered by a test.
- Needs:   P_SPIKE-003
- Was:     B6
- Record:

### [ ] P_SPIKE-005  Checkpoint port
- Scope:   Port Condor's checkpoint save and restore.
- Output:  Restores match Condor's build; commit logs equal with and
           without checkpoint and restore.
- Needs:   P_SPIKE-003
- Was:     B3
- Record:

### [ ] P_SPIKE-006  Library-mode API
- Scope:   API that steps one hart one instruction and returns an
           instruction record; decide whether the STF writer moves onto
           that record.
- Output:  Library plus example driver whose commit log equals
           spike --log-commits.
- Needs:   P_SPIKE-005
- Was:     B5
- Record:

### [ ] P_SPIKE-007  Checkpoint gaps
- Scope:   Complete checkpoint state: vector registers, ELF symbols, LR/SC
           reservation.
- Output:  Checkpoint, restore and compare commit logs, including RVV
           code.
- Needs:   P_SPIKE-005
- Was:     B4
- Record:

### [ ] P_SPIKE-008  ua-spike specification
- Scope:   Specification of ua-spike as built after the ports, and as
           planned for the UPE work (section 15): repository and
           patch-stack structure, ported features, library-mode API, STF
           writer, checkpoint contents, compliance CI, rebase process.
           Written from POR: Functional model work and the ua-spike
           repo.
- Output:  planning/ua_spike_spec.md (DE approval required).
- Needs:   P_SPIKE-004, P_SPIKE-006, P_SPIKE-007
- Was:     (new)
- Record:

## 11. Flow

### [ ] P_FLOW-001  Flow sketch
- Scope:   One-page sketch of the study flow, workload to results, enough
           to state what a trace must carry.
- Output:  Sketch in section 4 of this document (DE approval
           required).
- Needs:   --
- Was:     (new)
- Record:

### [ ] P_FLOW-002  Flow definition
- Scope:   Full study flow definition, workload to weighted results, with
           the names and locations of every artifact.
- Output:  Section 4 of this document with a flow diagram (DE approval
           required).
- Needs:   P_FLOW-001, P_SPIKE-003
- Was:     (new)
- Record:

### [ ] P_FLOW-003  Toolchain selection and install
- Scope:   Select the cross-compiler (GCC and/or Clang, version, -march
           and -mabi defaults) for all ua-perf workloads. Script the
           install of every package and repo ua-perf needs: compiler,
           riscv-tests, Spike/ua-spike build deps, stf_lib, SimPoint,
           map/Sparta deps. Interim: depend on a /usr/local install.
- Output:  Compiler decision (DE approval required); install script
           with pinned versions; CI uses the same script.
- Needs:   --
- Was:     (new)
- Record:

### [ ] P_FLOW-004  Workload set build
- Scope:   Fetch at pinned commits and build the initial workload set
           (section 14), bare metal for Spike, with self-checks and
           instruction counts at a small and a large size; includes four
           new RVV kernels (strided, indexed, segment, masked).
- Output:  workloads/ in ua-perf with fetch script and build; sources are
           not copied into the repo.
- Needs:   P_FLOW-003 (interim: the /usr/local compiler)
- Was:     (new)
- Record:

### [ ] P_FLOW-005  SimPoint tool integration
- Scope:   Integrate the SimPoint tool with ua-spike BBV output.
- Output:  Regions and weights from one small workload.
- Needs:   P_SPIKE-003
- Was:     part of F1
- Record:

### [ ] P_FLOW-006  Region flow on one workload
- Scope:   End-to-end region flow for one workload: BBVs, regions,
           checkpoints, warmup, STF per region with weights.
- Output:  Region set and STF files for one workload, reproducible by
           script.
- Needs:   P_FLOW-002, P_FLOW-005, P_SPIKE-004, P_SPIKE-005
- Was:     F1, trace-mode part of F2
- Record:

### [ ] P_FLOW-007  Initial workload library
- Scope:   Run the P_FLOW-006 flow on each P_FLOW-004 workload.
- Output:  Prepared STF region library with weights.
- Needs:   P_FLOW-006, P_FLOW-004
- Was:     (new)
- Record:

## 12. ua-perf

ua-perf in trace mode (UPT) first; execution mode (UPE) is in the backlog.
Specification: P_PERF-001 output, covering both modes.

### [ ] P_PERF-001  ua-perf specification
- Scope:   Specification of ua-perf for both modes, UPT and UPE: model
           structure, instruction source interface, parameters, reports,
           and what differs between the modes.
- Output:  planning/ua_perf_spec.md (DE approval required).
- Needs:   P_FLOW-001
- Was:     (new)
- Record:

### [ ] P_UPT-001  UPT skeleton
- Scope:   ua-perf on Sparta reading STF through stf_lib and decoding
           through aspenapi, with an in-order pipeline.
- Output:  An STF trace retires with an IPC report, CI green.
- Needs:   P_PERF-001, P_ASPEN-006
- Was:     D1
- Record:

### [ ] P_UPT-002  UPT in-order baseline and reports
- Scope:   Run UPT on the P_FLOW-007 library with SimPoint-weighted reports.
- Output:  Weighted IPC per workload; a subset in CI.
- Needs:   P_UPT-001, P_FLOW-007
- Was:     (new)
- Record:

Work after P_UPT-002 is in section 15 and gets IDs when it is scheduled.

## 13. Recurring

### P_SPIKE-R1  Monthly upstream rebase
- Scope:   Rebase ua-spike on upstream Spike; move aspenapi's
           riscv-opcodes pin and ua-perf's submodule pins to match.
- Output:  CI green in ua-spike, aspenapi and ua-perf.
- Was:     B10
- Log:

## 14. Decisions

Decided:

- Target ISA: RVA23S64.
- Performance model: ua-perf on Sparta.
- Functional model: ua-spike, upstream Spike plus a uarchlabs patch
  stack; Condor's BBV, ROI, warmup, STF writer and checkpoint features
  ported.
- Trace format: STF, through sparcians stf_lib; uatf abandoned
  (2026-11-30).
- ISA data: aspenapi backed by riscv-opcodes, replacing Mavis.
- UPT is correct path only (2026-11-19).
- Multicore stores become visible through a model-timed store buffer
  (2026-11-19).
- Initial workload set: riscv-tests benchmarks (scalar and vector),
  four RVV kernels (strided, indexed, segment, masked), Dhrystone,
  CoreMark, CoreMark-PRO. Bare metal, no proxy kernel (only the C
  library functions needed); -O3; -march an explicit RVA23S64
  extension list, as GCC has no profile switch (2026-11-30).

Open:

- [ ] User-mode only or full-system Linux workloads (from the POR).
- [ ] Confirm with Condor that bb_tracer.cc/.h are BSD-3 (from the POR).
- [ ] riscv-arch-test in ua-spike CI with Sail (from the POR).

## 15. Backlog

Carried from the POR with their POR IDs. Each gets a component ID when it
is scheduled.

- UPE: B7 store buffer, B8 undo log and step_at, D5 execution-driven
  source and wrong path, F2 execution-mode region runner.
- Performance model: D2 event logger, D3 out-of-order core, D6 memory
  system, D7 multicore, D8 parameter audit.
- RTL correlation: E1 event schema, E2 pacino monitors, E3 diff tool,
  E4 micro-benchmark suite, E5 region correlation.
- Studies: F3 sweep driver, F4 results store and reports, F5 first full
  parameter study.

## 16. History

| Date       | Change                                                      |
|------------|-------------------------------------------------------------|
| 2026-11-29 | Roadmap created from the POR task sequence; component IDs;  |
|            | ua-tf research tasks added; milestones M1-M6 and decisions  |
|            | sections added; spec tasks ASPEN-010, SPIKE-008 added; task |
|            | scopes trimmed to what, not how; PERF-001 ua-perf spec      |
|            | added; UATF-001 criteria moved to TD-02.                    |
| 2026-11-30 | FLOW-003 toolchain selection and install added before       |
|            | UATF-003; cross-compiler updated to Embecosm 20250309.      |
| 2026-11-30 | Task IDs widened to three digits (UATF-01 is UATF-001).     |
| 2026-11-30 | Decision: uatf justification threshold, 10% smaller.        |
| 2026-11-30 | IDs prefixed P_; task ID equals task file ID. UATF          |
|            | renumbered: survey split into P_UATF-001/002 (done);        |
|            | old 002->003, 000->004, 004->005, 005->006, 003->007        |
|            | (baseline, now on existing traces, M2), 006->008, 007->009, |
|            | 008->010. P_SP-004 workload set added; M1 gate no longer    |
|            | needs a measured baseline. Workload set decided.            |
| 2026-11-30 | SP folded into FLOW (SimPoint is a reference tool, used in  |
|            | the flow): P_SP-004->P_FLOW-004, 001->005, 002->006,        |
|            | 003->007.                                                   |
| 2026-11-30 | P_UATF-003 is now the uatf specification v1, written from   |
|            | the surveys; the requirements step is removed and           |
|            | P_UATF-005 dropped. P_FLOW-001 no longer blocks uatf and    |
|            | moves to M5; M1 gate is DE approval of the spec.            |
| 2026-11-30 | uatf abandoned; the trace format is STF (stf_lib). Tasks    |
|            | P_UATF-001 to -010 and milestones M1, M2 removed; stf_lib   |
|            | added to components; P_SPIKE-006 is now the STF writer      |
|            | (port of Condor's Spike-STF); P_SPIKE-005 and P_UPT-001 no  |
|            | longer need a uatf library.                                 |
| 2026-11-30 | uatf task files kept, marked abandoned; STF survey renamed  |
|            | misc/stf_survey.md and kept as the STF reference.           |
| 2026-11-30 | TD-01 closed. P_SPIKE-006 scope matches the POR: STF        |
|            | through stf_lib, Condor's code ported or new.               |
| 2026-11-30 | P_SPIKE-006 ports Condor's stf_tracer.h and stf_handler.h.  |
| 2026-11-30 | ua-spike tasks in numeric order: P_SPIKE-008 (ua-spike      |
|            | specification) moves after P_SPIKE-007 and is written from  |
|            | the completed ports; P_SPIKE-003 no longer needs it.        |
| 2026-11-30 | aspenapi tasks in numeric order: the specification          |
|            | (P_ASPEN-010) is now P_ASPEN-008, after P_ASPEN-007, and no |
|            | longer blocks P_ASPEN-005; pacino decode generator          |
|            | 008->009; custom-instruction path 009->010. No task files   |
|            | existed for them.                                           |
| 2026-11-30 | ua-spike Condor ports grouped first: P_SPIKE-004 is the STF |
|            | writer port (was -006, no longer needs library mode),       |
|            | checkpoint port -004->-005, library-mode API -005->-006.    |
|            | STF output equals Condor's except DE-approved corrections.  |
| 2026-11-30 | Section 1: this document supersedes the POR's Roadmap and   |
|            | Task sequence sections; the POR keeps rationale and design  |
|            | detail until the component specifications exist.            |
| 2026-11-30 | POR deprecated and renamed                                  |
|            | uarchlabs_perf_model_POR_deprecated.md, reference only.     |
|            | Section 1 updated: this document is the plan.               |
| 2026-11-30 | Section 14 corrected: Condor's STF writer is ported with    |
|            | the BBV, ROI, warmup and checkpoint features.               |
