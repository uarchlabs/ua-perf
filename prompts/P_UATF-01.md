<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
=============================================================
# Task Header
=============================================================
:: HEADER:START ::

| Field        | Value                   | Notes                    |
|--------------|-------------------------|--------------------------|
| Task ID      | P_UATF-01               |                          |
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

Roadmap UATF-01, part 1 of 2: trace format survey, STF in depth. STF is
the primary competitor to uatf. This task inventories what STF contains,
how it encodes, compresses, writes and reads it, verifies the claims made
about STF in an earlier code review, and estimates where a new format
could do better on compression and file I/O. Analysis from source only;
no measurements. Part 2 is P_UATF-02 (other formats and the overall
determination).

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
P_UATF-01

## Context Loaded
@ext/stf_lib/README.md

## Context Comments
ext/stf_lib is a clone of https://github.com/sparcians/stf_lib at commit
da90b0d410877d65849eb89332e392df67a5a2e9 (2026-09-28), built by the DE
in ext/stf_lib/release. The source to analyze is ext/stf_lib/stf-inc
(headers, 74 files), ext/stf_lib/lib (implementation) and
ext/stf_lib/stfpy. Start from stf_record_types.hpp, stf_enums.hpp,
stf_writer.hpp, stf_reader.hpp and the stf_compressed_* headers, and
follow the code from there.

How Spike drives the STF writer is in Condor's Spike-STF, available in
the ext/ua-spike submodule as the remote branch
origin/vendor/condor-devel. The relevant files are riscv/stf_tracer.h,
riscv/stf_handler.h and scripts/run-spike-stf.sh. Read them with
"git -C ext/ua-spike show origin/vendor/condor-devel:<path>" and
"git -C ext/ua-spike grep ... origin/vendor/condor-devel". Do not check
the branch out.

## Hypothesis

uatf can achieve materially higher compression and faster file I/O than
STF for the same trace content. This task tests the STF side of that
claim: it establishes what STF does, verifies or refutes the specific
claims H1-H10 below from source, and estimates the size of the
opportunity. It does not design uatf.

## Background

ua-perf is the uarchlabs RISC-V RVA23S64 performance model. Its trace
mode (UPT) reads uatf trace files written by ua-spike. uatf is to be
defined; STF is the format it must improve on. The DE's goals for uatf
over STF are higher compression and faster file I/O.

An earlier code review of stf_lib (same commit) made the claims below.
They have not been checked. Treat each as a hypothesis to verify against
the source, not as fact.

- H1  Each instruction is written as separate records, each with a 1-byte
      type tag and fixed-width fields, compressed with zstd level 3 in
      independent chunks of 100,000 instructions.
- H2  Uncompressed record sizes: opcode 5 bytes (32-bit) or 3 bytes
      (16-bit), PC implied; register operand 12 bytes (register number
      2, operand type 1, value always 8); memory access 14 bytes
      (address 8, size 2, attributes 2, type 1); memory content 9 bytes
      (always 8 data bytes, even for a byte access); branch target 9
      bytes (full 64-bit target).
- H3  A typical load with two source and one destination operands is
      about 64 bytes before compression.
- H4  Source register values are redundant: each equals the last value
      written to that register, so a reader could rebuild them. This is
      about two-thirds of register bytes.
- H5  The opcode is repeated for every dynamic instruction.
- H6  Every field goes through a virtual fwrite_ with a bounds check and
      copy: about 15 calls for a 64-byte load.
- H7  Compression runs on one background thread with one chunk in
      flight.
- H8  Reading builds a pool-allocated object per record through a
      factory, unpacked field by field through virtual reads, and filed
      in a per-instruction map of vectors.
- H9  Decompression runs on one thread, one chunk ahead, although chunks
      are independent.
- H10 A format designed for the purpose could be 3-10x smaller with
      register and memory data (2-4x instruction-only), write 2-5x
      faster and read 5-20x faster, at the library level.

## Binding Previous Decisions

- uatf v1 carries the correct path only. Record whether STF can carry
  wrong-path instructions, but do not treat it as a requirement.
- The target ISA is RVA23S64, including the vector extension.
- UATF-01 is analysis only. Size and speed figures are estimates derived
  from source and stated reasoning, never measurements.

## Specific Requirements

1. Record inventory. List every STF record type: its purpose, every
   field with its width, when it is emitted (header, per instruction,
   per event), and whether it is required or optional. Include header
   records (ISA, VLEN, page table, version, comments) and note the
   transaction (protocol) trace kind separately and briefly.

2. Content against the criteria. For STF, state what is and is not
   carried, and how, for each criterion:
   - Content: PC, encoding, register numbers and values, memory address,
     size and data, exceptions and interrupts, CSR side effects.
   - RVA23 content: vector element addresses for strided, indexed and
     segment accesses, masks, fault-only-first, vl/vtype state; virtual
     and physical addresses; privilege mode; trap entry and resume.
   - Size: bytes per instruction, with and without values.
   - Speed: write and read path cost.
   - Compression method and settings.
   - Random access and region seek.
   - Wrong-path support.
   - Multi-hart support and per-hart ordering.
   - Versioning and extensibility.
   - Tooling.
   - License.
   Compression and file I/O are the primary criteria; cover them in the
   most depth.

3. Uncompressed byte cost. From the record layouts, compute the
   uncompressed bytes for these instruction classes as Spike-STF emits
   them: integer ALU, load, store, taken and not-taken conditional
   branch, indirect jump, compressed instruction, CSR access, trap,
   unit-stride vector load, strided vector load, indexed vector load,
   segment vector load. Show the record-by-record sum for each.

4. How Spike-STF uses the writer. From the Condor sources, describe
   which records are written per instruction, which are optional or
   controlled by options, and anything the tracer adds beyond stf_lib.

5. Compression. Describe chunking, chunk size, zstd level and settings,
   dictionary use, threading, chunk index and how a reader seeks.

6. Write and read paths. Trace the per-instruction call path on write
   and on read: calls, virtual dispatch, copies, allocations, buffering,
   threading. Identify the dominant costs.

7. Hypotheses. For each of H1-H10 give a verdict: confirmed, partly
   confirmed or refuted, with evidence as file:line references into
   stf_lib at the commit above (or the Condor files). Where a figure
   differs, give the corrected figure. For H10, give your own estimate
   with reasoning.

8. Opportunities. List the techniques by which a new format could
   improve on STF in compression or file I/O. For each: the STF
   behavior it addresses (with evidence), the estimated gain as a range
   with the reasoning, what it costs (complexity, loss of generality,
   reader or writer work), and what UATF-03 (STF baseline measurement)
   and UATF-06 (uatf benchmark) must measure to confirm it.

9. Sources. Every claim cites its source: a file:line at the stated
   commit, or a URL with version, commit or date. Mark every number as
   one of: from source (exact), derived (computed from source), or
   estimated (reasoned, not measured).

## Constraints

- No measurements. Do not run benchmarks, time anything, or produce
  file sizes or speeds by running code. The build in ext/stf_lib/release
  may be read (for example generated headers) but not used to measure.
- Do not modify anything under ext/. Do not check out branches or
  change the state of any submodule.
- Do not write to planning/, pa_handoffs/, templates/ or CLAUDE.md.
- Do not design uatf. Opportunities name techniques and their effect on
  STF's costs; they do not specify a format.
- Do not commit. The DE commits.
- Web access is optional for this task; stf_lib source is the primary
  source. Use the web only for STF documentation or history, cited.
- ASCII only, 80-column lines, in every file written.
- Use "performance model", not "timing model".

## Deliverables

1. misc/uatf_survey_stf.md: the STF analysis covering requirements 1-9,
   with the standard SPDX header and FILE/SOURCE/STATUS/UPDATED/CONTACT
   block used by the other markdown files in this repo, STATUS DRAFT.
   Sections in requirement order; a summary of at most one page first.

2. The RESULTS block of this task file (prompts/P_UATF-01.md) filled in
   per the template. "Test Case Results" lists the H1-H10 verdicts in
   one line each. "RVA23 compliance risks and gaps noticed" lists the
   RVA23 content STF cannot carry. Leave the HEADER and DISCUSSION
   blocks unchanged.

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
- misc/uatf_survey_stf.md

:: RESULTS:END ::

=============================================================
:: CONTEXT:START ::
=============================================================

:: CONTEXT:END ::
