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
handed to the IA as one or more task files.

This document holds milestones, tasks, status and decisions. It does not
hold rationale or implementation detail; those belong in the component
specification (planning) files. Until those files exist, the material is
in planning/uarchlabs_perf_model_POR.md, cited as "POR: <section>".

Unforked third-party components are reference only and are not developed
under this plan. Forked and uarchlabs components have their tasks here.

The driving testcase is uarchlabs pacino (FIXME: url).

## 2. Terminology

- ua-perf: the uarchlabs RISC-V RVA23S64 performance model.
- UPT, ua-perf-trace: ua-perf driven from uatf files. Correct path only.
- UPE, ua-perf-exe: ua-perf driven from RISC-V ELFs through ua-spike in
  library mode. Shows wrong-path effects.
- Correct path: the instructions the program architecturally retires.
- Wrong path: instructions fetched and executed after a mispredicted
  branch or jump and later flushed. They never retire.
- uatf: the uarchlabs trace format, written by ua-spike, read by ua-perf.
- Study: a parameter set, a uatf (or region) set from the workload
  library, and a metric selection, run on UPT or UPE.

## 3. Components

| Name           | Kind      | Role                                        |
|----------------|-----------|---------------------------------------------|
| ua-perf        | uarchlabs | The performance model, UPT and UPE          |
| ua-tf          | uarchlabs | Trace format spec, library and tools        |
| ua-spike       | fork      | Spike plus BBV, checkpoints, library mode,  |
|                |           | uatf writer                                 |
| aspenapi       | uarchlabs | ISA data access: riscv-opcodes plus layer,  |
|                |           | generators, run-time C++ API                |
| Spike          | reference | Golden execution model (riscv-isa-sim)      |
| riscv-opcodes  | reference | Golden encodings, pinned by aspenapi        |
| UDB            | reference | Profile and CSR detail, used selectively    |
| map/Sparta     | reference | Modeling framework: clocking, stats, params |
| SimPoint       | reference | Representative region selection from BBVs   |
| riscv-tests    | reference | ISA tests used by ua-spike compliance CI    |
| cross-compiler | reference | riscv-embecosm-embedded-ubuntu2204-20250309 |
|                |           | in /usr/local (interim, until FLOW-003);    |
|                |           | /tools is legacy; existing STF traces in    |
|                |           | the tree were built with it                 |
| pacino         | uarchlabs | RTL target for correlation                  |

FIXME: urls for each component.

## 4. Flow

The end-to-end flow (workload to study results) is defined by FLOW-001
(sketch) and FLOW-002 (full definition). This section is filled in by
FLOW-002.

## 5. Conventions

- Tasks are done in the order listed. "Needs" names the tasks that must be
  complete first; tasks whose needs are met may run in parallel.
- IDs are per component: UATF, ASPEN, SPIKE, FLOW, SP, PERF, UPT, with
  a three-digit number (UATF-001). IDs are never reused. "Was" gives the
  POR step ID where one existed.
- Task files are prompts/P_<ID>.md. Files written before 2026-11-30
  keep their two-digit names (P_UATF-01, P_UATF-02, P_UATF-01a).
- Each task has a check box: [ ] open, [x] done, [-] dropped.
- Scope says what a task delivers, not how. How is in the component
  specification file and the task file.
- "Record" holds the completion date, the commit sha and the task file.
  Detail (counts, findings, follow-ons) stays in the task file.
- Recurring work is in section 13 and has no check box.
- A milestone is checked when its gate passes, not when its tasks are
  done.

## 6. Milestones

### [ ] M1  Trace format direction
- Tasks:   UATF-001, FLOW-001, UATF-002, FLOW-003, UATF-003
- Gate:    uatf requirements approved by the DE, with size and speed
           targets set against a measured STF baseline.

### [ ] M2  ua-tf v1
- Tasks:   UATF-000, UATF-004, UATF-005, UATF-006, UATF-007
- Gate:    The M1 STF traces convert to uatf with equal content, and uatf
           meets the M1 targets or the DE accepts the measured result.

### [ ] M3  ISA data for UPT
- Tasks:   ASPEN-010, ASPEN-005, ASPEN-006, ASPEN-007
- Gate:    The generated decoder covers every RVA23S64 encoding and agrees
           with the reference evaluator in CI.

### [ ] M4  ua-spike writes uatf
- Tasks:   SPIKE-008, SPIKE-003, SPIKE-004, SPIKE-005, SPIKE-006, SPIKE-007
- Gate:    ua-spike writes uatf equal to the converter output on the same
           workload; BBVs and checkpoint restores match Condor's build.

### [ ] M5  Region library
- Tasks:   FLOW-002, SP-001, SP-002, SP-003
- Gate:    A weighted uatf region library for the initial workloads,
           rebuilt from scratch by script.

### [ ] M6  UPT first results
- Tasks:   PERF-001, UPT-001, UPT-002
- Gate:    UPT runs the region library and reports SimPoint-weighted IPC
           per workload; a subset runs in CI.

Not in a milestone: UATF-008, ASPEN-008, ASPEN-009.

## 7. Index

| #  | ID        | Name                                       | Status |
|----|-----------|--------------------------------------------|--------|
| 1  | UATF-001  | Trace format survey                        | [ ]    |
| 2  | FLOW-001  | Flow sketch                                | [ ]    |
| 3  | UATF-002  | uatf requirements and decisions            | [ ]    |
| 4  | FLOW-003  | Toolchain selection and install            | [ ]    |
| 5  | UATF-003  | STF baseline measurement                   | [ ]    |
| 6  | UATF-000  | Create ua-tf repo                          | [ ]    |
| 7  | UATF-004  | uatf specification v1                      | [ ]    |
| 8  | UATF-005  | uatf reader and writer library v1          | [ ]    |
| 9  | UATF-006  | STF to uatf converter and benchmark        | [ ]    |
| 10 | UATF-007  | uatf command-line tools                    | [ ]    |
| 11 | ASPEN-001 | Create aspenapi repo                       | [x]    |
| 12 | ASPEN-002 | Layer schema v1                            | [x]    |
| 13 | ASPEN-003 | Python library and merged database         | [x]    |
| 14 | ASPEN-004 | Operand-pattern catalogue                  | [x]    |
| 15 | ASPEN-010 | aspenapi specification                     | [ ]    |
| 16 | ASPEN-005 | RVA23S64 scalar and privileged layer data  | [ ]    |
| 17 | ASPEN-006 | Model generator and run-time C++ API       | [ ]    |
| 18 | ASPEN-007 | Vector layer data                          | [ ]    |
| 19 | SPIKE-001 | Create ua-spike repo                       | [x]    |
| 20 | SPIKE-002 | Compliance CI                              | [x]    |
| 21 | SPIKE-008 | ua-spike specification                     | [ ]    |
| 22 | SPIKE-003 | BBV, ROI and warmup port                   | [ ]    |
| 23 | SPIKE-004 | Checkpoint port                            | [ ]    |
| 24 | SPIKE-005 | Library-mode API                           | [ ]    |
| 25 | SPIKE-006 | uatf writer                                | [ ]    |
| 26 | SPIKE-007 | Checkpoint gaps                            | [ ]    |
| 27 | FLOW-002  | Flow definition                            | [ ]    |
| 28 | SP-001    | SimPoint tool integration                  | [ ]    |
| 29 | SP-002    | Region flow on one workload                | [ ]    |
| 30 | SP-003    | Initial workload library                   | [ ]    |
| 31 | PERF-001  | ua-perf specification                      | [ ]    |
| 32 | UPT-001   | UPT skeleton                               | [ ]    |
| 33 | UPT-002   | UPT in-order baseline and reports          | [ ]    |
| 34 | UATF-008  | uatf tuning                                | [ ]    |
| 35 | ASPEN-008 | pacino decode generator                    | [ ]    |
| 36 | ASPEN-009 | Custom-instruction path                    | [ ]    |

## 8. ua-tf

uatf files are compressed execution traces written by ua-spike and read by
UPT. Specification: UATF-002 and UATF-004 outputs.

### [ ] UATF-001  Trace format survey
- Scope:   Research. Survey existing instruction trace formats on a common
           set of criteria and identify where uatf can improve on them.
           Formats: STF, ChampSim, gem5 elastic and protobuf traces,
           Antmicro TBM and its Renode traces, DynamoRIO drmemtrace,
           Sniper SIFT, CVP-1, RISC-V E-Trace/N-Trace, the Spike commit
           log, and columnar containers (Parquet/Arrow, protobuf).
           Criteria: TD-02 in PROJECT_STATUS.md.
- Output:  misc/uatf_survey_stf.md (STF in depth) and misc/uatf_survey.md
           (other formats, comparison, content inventory), with a
           determination of whether uatf can improve on STF in
           compression and file I/O. Estimates only, no measurements.
- Needs:   --
- Was:     (new)
- Tasks:   P_UATF-01 (STF), P_UATF-02 (other formats, determination)
- Record:

### [ ] FLOW-001  Flow sketch
- Scope:   One-page sketch of the study flow, workload to results, enough
           to state what a trace must carry.
- Output:  Sketch in section 4 of this document (DE approval required);
           trace requirements handed to UATF-002.
- Needs:   --
- Was:     (new)
- Record:

### [ ] UATF-002  uatf requirements and decisions
- Scope:   uatf requirements from UPT, SimPoint regions, RTL correlation
           and trace tools; open format decisions put to the DE with
           options; size and speed targets against the UATF-003 baseline.
- Output:  planning/uatf_requirements.md with the DE decisions (DE
           approval required).
- Needs:   UATF-001, FLOW-001
- Was:     (new)
- Record:

### [ ] FLOW-003  Toolchain selection and install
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

### [ ] UATF-003  STF baseline measurement
- Scope:   Measure STF file size, write speed and read speed on a fixed
           workload set (DE selects), and the trace writer's share of
           generation time.
- Output:  Reproducible measurement report; workload set and STF traces
           kept for UATF-006.
- Needs:   FLOW-003
- Was:     (new)
- Record:

### [ ] UATF-000  Create ua-tf repo
- Scope:   Create uarchlabs/ua-tf with CI; add it to ua-perf as the
           submodule ext/ua-tf.
- Output:  ua-tf repo with CI green; ua-perf pins it, CI green.
- Needs:   --
- Was:     (new)
- Record:

### [ ] UATF-004  uatf specification v1
- Scope:   Format specification meeting the UATF-002 requirements. Correct
           path only, with a reserved wrong-path record kind that v1
           readers skip (section 14).
- Output:  uatf spec v1 in ext/ua-tf (DE approval required).
- Needs:   UATF-000, UATF-002
- Was:     C1
- Record:

### [ ] UATF-005  uatf reader and writer library v1
- Scope:   Reader and writer implementing spec v1, including the
           instruction record shared by ua-spike and UPT.
- Output:  ua-tf library v1 with round-trip tests, CI green.
- Needs:   UATF-004
- Was:     C2
- Record:

### [ ] UATF-006  STF to uatf converter and benchmark
- Scope:   Convert the UATF-003 STF traces to uatf and benchmark against
           the baseline.
- Output:  Converter; benchmark report; go/no-go on UATF-008.
- Needs:   UATF-003, UATF-005
- Was:     C3
- Record:

### [ ] UATF-007  uatf command-line tools
- Scope:   Trace tools: dump, statistics, region extract.
- Output:  Tools with tests in ext/ua-tf.
- Needs:   UATF-005
- Was:     C5
- Record:

### [ ] UATF-008  uatf tuning
- Scope:   Size and speed improvements justified by the UATF-006 results.
- Output:  ua-tf library v1.1 meeting the UATF-002 targets.
- Needs:   UATF-006
- Was:     C4
- Record:

## 9. aspenapi

ISA data for ua-perf and pacino, backed by riscv-opcodes. Specification:
ASPEN-010 output.

### [x] ASPEN-001  Create aspenapi repo
- Scope:   Create uarchlabs/aspenapi from the Aspen data structures and
           API.
- Output:  Repo with CI.
- Needs:   --
- Was:     A1
- Record:  2026-11-21, CI green (POR history v2)

### [x] ASPEN-002  Layer schema v1
- Scope:   Schema for the microarchitecture layer over riscv-opcodes.
- Output:  Schema, ID registry and validator.
- Needs:   ASPEN-001
- Was:     A2
- Record:  2026-11-25, CI green (POR history v3)

### [x] ASPEN-003  Python library and merged database
- Scope:   Merge pinned riscv-opcodes with the layer into one instruction
           database covering RVA23S64.
- Output:  Merged instruction database with tests.
- Needs:   ASPEN-002
- Was:     A3
- Record:  2026-11-26, CI green (POR history v4)

### [x] ASPEN-004  Operand-pattern catalogue
- Scope:   Catalogue of the operand patterns of every RVA23S64
           instruction, reviewed against the spec, Spike and pacino.
- Output:  Reviewed catalogue encoded as layer variants.
- Needs:   ASPEN-003
- Was:     A9
- Record:  2026-11-27, aspenapi 6df2a1b (POR history v5). Follow-on:
           271 masked vector vd = v0 cases handed to pacino RTL work,
           needed by ASPEN-008.

### [ ] ASPEN-010  aspenapi specification
- Scope:   Specification of aspenapi as built and as planned: data
           sources, layer, library, generators, run-time API, CI checks.
           Written from POR: ISA data and the aspenapi repo.
- Output:  planning/aspenapi_spec.md (DE approval required).
- Needs:   --
- Was:     (new)
- Record:

### [ ] ASPEN-005  RVA23S64 scalar and privileged layer data
- Scope:   Layer data for the RVA23S64 scalar and privileged extensions.
- Output:  Scalar layer complete, CI green.
- Needs:   ASPEN-004, ASPEN-010
- Was:     A4
- Record:

### [ ] ASPEN-006  Model generator and run-time C++ API
- Scope:   Generated decoder and run-time C++ API for ua-perf.
- Output:  Decoder and API usable by UPT-001; CI check against the
           reference evaluator.
- Needs:   ASPEN-005
- Was:     A5
- Record:

### [ ] ASPEN-007  Vector layer data
- Scope:   Layer data for the RVA23S64 vector extensions.
- Output:  Full RVA23S64 coverage, CI green.
- Needs:   ASPEN-006
- Was:     A7
- Record:

### [ ] ASPEN-008  pacino decode generator
- Scope:   Generated SystemVerilog decode tables for pacino.
- Output:  ua-perf and pacino decode tables agree, checked in CI.
- Needs:   ASPEN-006, ASPEN-004 follow-on resolved in pacino
- Was:     A6
- Record:

### [ ] ASPEN-009  Custom-instruction path
- Scope:   Path for adding a custom instruction to ua-spike, aspenapi and
           pacino.
- Output:  One custom instruction flows to ua-spike, ua-perf and pacino.
- Needs:   ASPEN-006, SPIKE-001
- Was:     A8
- Record:

## 10. ua-spike

Upstream Spike plus a uarchlabs patch stack. Specification: SPIKE-008
output.

### [x] SPIKE-001  Create ua-spike repo
- Scope:   Create uarchlabs/ua-spike from upstream Spike.
- Output:  Repo builds, CI passes.
- Needs:   --
- Was:     B1
- Record:  2026-11-26, CI green (POR history v4)

### [x] SPIKE-002  Compliance CI
- Scope:   CI that checks ua-spike against stock upstream Spike on every
           push.
- Output:  Compliance guard, 371 tests.
- Needs:   SPIKE-001
- Was:     B9
- Record:  2026-11-26, CI green (POR history v4)

### [ ] SPIKE-008  ua-spike specification
- Scope:   Specification of ua-spike as built and as planned: repository
           and patch-stack structure, ported features, library-mode API,
           uatf writer, checkpoint contents, compliance CI, rebase
           process. Written from POR: Functional model work and the
           ua-spike repo.
- Output:  planning/ua_spike_spec.md (DE approval required).
- Needs:   --
- Was:     (new)
- Record:

### [ ] SPIKE-003  BBV, ROI and warmup port
- Scope:   Port Condor's BBV generation, ROI and warmup features, without
           STF.
- Output:  BBVs and ROI counts match Condor's build on reference
           workloads.
- Needs:   SPIKE-002, SPIKE-008
- Was:     B2
- Record:

### [ ] SPIKE-004  Checkpoint port
- Scope:   Port Condor's checkpoint save and restore.
- Output:  Restores match Condor's build; commit logs equal with and
           without checkpoint and restore.
- Needs:   SPIKE-003
- Was:     B3
- Record:

### [ ] SPIKE-005  Library-mode API
- Scope:   API that steps one hart one instruction and returns the shared
           instruction record from UATF-005.
- Output:  Library plus example driver whose commit log equals
           spike --log-commits.
- Needs:   SPIKE-004, UATF-005
- Was:     B5
- Record:

### [ ] SPIKE-006  uatf writer
- Scope:   Write uatf from ua-spike for whole runs and for regions.
- Output:  uatf content equal to the UATF-006 converter output on the same
           workload.
- Needs:   SPIKE-005
- Was:     B6
- Record:

### [ ] SPIKE-007  Checkpoint gaps
- Scope:   Complete checkpoint state: vector registers, ELF symbols, LR/SC
           reservation.
- Output:  Checkpoint, restore and compare commit logs, including RVV
           code.
- Needs:   SPIKE-004
- Was:     B4
- Record:

## 11. SimPoint and flow

### [ ] FLOW-002  Flow definition
- Scope:   Full study flow definition, workload to weighted results, with
           the names and locations of every artifact.
- Output:  Section 4 of this document with a flow diagram (DE approval
           required).
- Needs:   FLOW-001, SPIKE-003
- Was:     (new)
- Record:

### [ ] SP-001  SimPoint tool integration
- Scope:   Integrate the SimPoint tool with ua-spike BBV output.
- Output:  Regions and weights from one small workload.
- Needs:   SPIKE-003
- Was:     part of F1
- Record:

### [ ] SP-002  Region flow on one workload
- Scope:   End-to-end region flow for one workload: BBVs, regions,
           checkpoints, warmup, uatf per region with weights.
- Output:  Region set and uatf files for one workload, reproducible by
           script.
- Needs:   FLOW-002, SP-001, SPIKE-004, SPIKE-006
- Was:     F1, trace-mode part of F2
- Record:

### [ ] SP-003  Initial workload library
- Scope:   Build the initial workloads (DE selects) and run the SP-002
           flow on each.
- Output:  Prepared uatf region library with weights.
- Needs:   SP-002
- Was:     (new)
- Record:

## 12. ua-perf

ua-perf in trace mode (UPT) first; execution mode (UPE) is in the backlog.
Specification: PERF-001 output, covering both modes.

### [ ] PERF-001  ua-perf specification
- Scope:   Specification of ua-perf for both modes, UPT and UPE: model
           structure, instruction source interface, parameters, reports,
           and what differs between the modes.
- Output:  planning/ua_perf_spec.md (DE approval required).
- Needs:   FLOW-001
- Was:     (new)
- Record:

### [ ] UPT-001  UPT skeleton
- Scope:   ua-perf on Sparta reading uatf and decoding through aspenapi,
           with an in-order pipeline.
- Output:  A uatf trace retires with an IPC report, CI green.
- Needs:   PERF-001, UATF-005, ASPEN-006
- Was:     D1
- Record:

### [ ] UPT-002  UPT in-order baseline and reports
- Scope:   Run UPT on the SP-003 library with SimPoint-weighted reports.
- Output:  Weighted IPC per workload; a subset in CI.
- Needs:   UPT-001, SP-003
- Was:     (new)
- Record:

Work after UPT-002 is in section 15 and gets IDs when it is scheduled.

## 13. Recurring

### SPIKE-R1  Monthly upstream rebase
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
  stack; Condor's BBV and checkpoint features ported without STF.
- Trace format: uatf, replacing STF.
- ISA data: aspenapi backed by riscv-opcodes, replacing Mavis.
- UPT is correct path only (2026-11-19).
- Multicore stores become visible through a model-timed store buffer
  (2026-11-19).
- uatf v1 is correct path only, with a reserved wrong-path record kind
  that v1 readers skip (2026-11-29). Tracked as TD-01.
- uatf justification threshold: uatf replaces STF if it is at least
  10% smaller (uatf <= 90% of STF size, 1.11x) at equal content, with
  read and write no slower. STF's dependencies (CMake, Boost) and
  code quality are secondary reasons, not sufficient alone
  (2026-11-30).

Open:

- [ ] Workload set for UATF-003 and SP-003.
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
