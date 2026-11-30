<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
=============================================================
# Task Header
=============================================================
:: HEADER:START ::

| Field        | Value                   | Notes                    |
|--------------|-------------------------|--------------------------|
| Task ID      | P_UATF-02               |                          |
| Date         | 2026.11.30              |                          |
| Module       | survey                  |                          |
| Run time     |                         |                          |
| Ctx %        |                         |                          |
| Model        |                         |                          |
| Resume sha   |                         |                          |
| PA session   | 001                     |                          |

Task:   [x] experiment  [ ] implementation  [ ] debug
        [ ] cleanup     [ ] testbench       [ ] verification
Mode:   [x] automated   [ ] manual          [ ] interactive
Status: [ ] in-progress [ ] complete        [ ] abandoned

# Task Overview

Roadmap UATF-01, part 2 of 2: trace format survey, other formats and the
overall determination. Inventories what other trace formats contain and
which compression and file I/O techniques they use, compares them with
STF (from P_UATF-01), and determines whether uatf can be an improvement
over STF in compression and file I/O. Analysis from published sources and
source code; no measurements. Runs after P_UATF-01 is complete.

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
P_UATF-02

## Context Loaded
@misc/uatf_survey_stf.md

## Context Comments
misc/uatf_survey_stf.md is the STF analysis from P_UATF-01. It is the
reference every other format is compared against, and the source of the
STF column in the comparison. Do not redo the STF analysis; if you find
an error in it, report it under "Other Notes" and do not edit that file.

## Hypothesis

uatf can achieve materially higher compression and faster file I/O than
STF for the same trace content. Other formats show which techniques
achieve that in practice and what content a trace for an RVA23S64
performance model must carry. This task tests whether the opportunities
found in P_UATF-01 are supported by what other formats do, and adds any
they missed.

## Background

ua-perf is the uarchlabs RISC-V RVA23S64 performance model. Its trace
mode (UPT) reads uatf trace files written by ua-spike. uatf is to be
defined; STF is the format it must improve on. The DE's goals for uatf
over STF are higher compression and faster file I/O. A secondary goal
of this survey is an inventory of what items and information other
trace formats carry.

## Binding Previous Decisions

- uatf v1 carries the correct path only. Record whether each format can
  carry wrong-path instructions, but do not treat it as a requirement.
- The target ISA is RVA23S64, including the vector extension.
- UATF-01 is analysis only. Size and speed figures are estimates or
  published figures, never measurements.

## Specific Requirements

1. Formats. Survey each of the following. Where a name is ambiguous,
   state which format or version was surveyed.
   - ChampSim trace format
   - gem5 elastic traces and gem5 protobuf instruction traces
   - Antmicro Trace-Based Model (TBM) and the Renode traces it consumes
   - DynamoRIO drmemtrace
   - Sniper SIFT
   - CVP-1 (Championship Value Prediction) traces
   - RISC-V E-Trace and N-Trace
   - The Spike commit log (--log-commits)
   - Columnar containers as possible carriers: Apache Parquet/Arrow and
     protobuf

2. Criteria. For each format, state what is and is not carried, and
   how, for each criterion:
   - Content: PC, encoding, register numbers and values, memory address,
     size and data, exceptions and interrupts, CSR side effects.
   - RVA23 content: vector element addresses for strided, indexed and
     segment accesses, masks, fault-only-first, vl/vtype state; virtual
     and physical addresses; privilege mode; trap entry and resume.
   - Size: bytes per instruction, with and without values.
   - Speed: write and read rate or path cost.
   - Compression method and settings.
   - Random access and region seek.
   - Wrong-path support.
   - Multi-hart support and per-hart ordering.
   - Versioning and extensibility.
   - Tooling.
   - License.
   Compression and file I/O are the primary criteria; cover them in the
   most depth. Write "not documented" where no source says, rather than
   guessing.

3. Techniques. For each format, list the compression and file I/O
   techniques it uses that STF does not, and say whether each could
   apply to uatf and at what cost.

4. Comparison table. One table, formats as rows (STF included, from
   P_UATF-01) and criteria as columns, kept within 80 columns; split it
   into several tables by criterion group if needed.

5. Determination. State whether uatf can be an improvement over STF in
   compression and in file I/O, separately. For each: the verdict
   (likely, possible, unlikely), the estimated gain as a range, the
   techniques that produce it ranked by estimated gain, the evidence
   from STF (P_UATF-01) and from the surveyed formats, and the risks.
   Reconcile with the P_UATF-01 opportunities: confirm, revise or
   reject each, and add any new ones.

6. Measurements to confirm. List what UATF-03 (STF baseline
   measurement) and UATF-06 (uatf benchmark) must measure to confirm or
   refute the determination, as concrete quantities.

7. Content inventory. A consolidated list of every item of information
   found across the surveyed formats, marking which formats carry it
   and whether STF does. This is input to the uatf requirements
   (UATF-02 in the roadmap), not a requirements list.

8. Sources. Every claim cites its source: a URL with version, commit or
   date, or a file:line in a named repo at a named commit. Mark every
   number as one of: published (from the source), derived (computed
   from a published layout) or estimated (reasoned, not measured).

## Constraints

- No measurements. Do not download traces to size them, run tools to
  time them, or produce sizes or speeds by running code.
- Web access is required. If web search or fetch is not available,
  stop and report it.
- Repositories may be cloned for reading source, into a scratch
  directory outside this repo only. Record the URL and commit of every
  clone used. Do not build them.
- Subagents may be used, one per format or group of formats. The main
  session writes the deliverables and checks that every cited source
  supports the claim made from it.
- Do not modify anything under ext/ or misc/uatf_survey_stf.md.
- Do not write to planning/, pa_handoffs/, templates/ or CLAUDE.md.
- Do not design uatf. Techniques and determination name what could be
  done and its effect; they do not specify a format.
- Do not commit. The DE commits.
- ASCII only, 80-column lines, in every file written.
- Use "performance model", not "timing model".

## Deliverables

1. misc/uatf_survey.md: the survey covering requirements 1-8, with the
   standard SPDX header and FILE/SOURCE/STATUS/UPDATED/CONTACT block
   used by the other markdown files in this repo, STATUS DRAFT. Order:
   summary and determination (at most one page), comparison table,
   measurements to confirm, content inventory, then one section per
   format. Refer to misc/uatf_survey_stf.md for STF detail rather than
   repeating it.

2. The RESULTS block of this task file (prompts/P_UATF-02.md) filled in
   per the template. "Test Case Results" states the compression and
   file I/O verdicts in one line each. "RVA23 compliance risks and gaps
   noticed" lists RVA23 content no surveyed format carries. Leave the
   HEADER and DISCUSSION blocks unchanged.

:: PROMPT:END ::

=============================================================
:: RESULTS:START ::
=============================================================

## Summary
RESULTS NOT YET WRITTEN -- replace this line when filling in.

## Test Matrix (testbench sessions only, omit otherwise)
Not applicable: survey task.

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
- misc/uatf_survey.md

:: RESULTS:END ::

=============================================================
:: CONTEXT:START ::
=============================================================

:: CONTEXT:END ::
