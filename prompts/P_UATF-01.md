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
| Run time     | 14m.40s                 |                          |
| Ctx %        | 33%                     |                          |
| Model        | claude-opus-5-5         |                          |
| Resume sha   | e298013b-de5b-4b6c-b5c3-e7f302d644ed |                          |
| PA session   | 001                     |                          |

Task:   [x] experiment  [ ] implementation  [ ] debug
        [ ] cleanup     [ ] testbench       [ ] verification
Mode:   [x] automated   [ ] manual          [ ] interactive
Status: [ ] in-progress [x] complete        [ ] abandoned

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

I've finished P_UATF-01. It's analysis from source only: nothing was run or
  timed, and nothing under ext/ was changed or checked out. The report is
  misc/uatf_survey_stf.md (STATUS DRAFT, sections 1-9 in requirement order, with
  a one-page summary first). I also filled in the RESULTS block of
  prompts/P_UATF-01.md. Both files pass the 80-column and ASCII-only checks, and
  nothing is committed.

  Hypothesis verdicts:
  - Confirmed: H2, H5, H7, H9.
  - Partly confirmed: H1, H3, H4, H6, H8, H10. None is refuted outright.
  - H6 correction: writes happen once per record, not once per field: two
    virtual fwrite_ calls per record. A load with two sources and one
    destination is 12 fwrite_ calls and 25 virtual calls in all.
  - H8 correction: the reader reuses record objects from a per-thread cache
    rather than allocating new ones, and reads all of a record's fields in a
    single virtual call.
  - H3 correction: Spike-STF writes 28 or 40 bytes for a load, not 64, because
    it never writes source operands.
  - H4 correction: the redundancy is real in the STF format, but there is
    nothing to save in Spike-STF output for the same reason.
  - H10: my estimates are 2-5x smaller with register and memory values, 2-4x
    smaller for instructions only, write 2-5x faster and read 5-15x faster, all
    at the library level.

  Findings you'll want to know about:
  - Spike-STF writes wrong register records.
    - CSR writes are recorded as integer registers numbered by the CSR address.
    - Vector register writes are recorded as integer registers with value 0.
    - Spike-STF never writes VLEN, vl/vtype, privilege mode or physical
      addresses, but it still sets the "contains physical addresses" flag.

    This is a fault in Condor's tracer, not in stf_lib, and ua-spike shouldn't
    inherit it.
  - STF can't carry everything RVA23 needs. Missing are vector masks, which
    element or segment field an access belongs to, the hypervisor V bit,
    two-stage address translation and wrong-path instructions. It also can't
    record a memory address without its data.
  - The compressed writer rewrites its whole index after every chunk. The total
    grows with the square of the chunk count: about 12 MB for a 100M-instruction
    trace, 1.2 GB at 1B and 120 GB at 10B. It doesn't matter at SimPoint region
    sizes.
  - Reading is the biggest opportunity. Building each instruction goes through
    per-record objects, a factory, an object cache and a record map. On size,
    about 42% of Spike-STF's memory-plus-register bytes are either derivable
    from the opcode or duplicates.

  Assumptions to check:
  - Instruction mix: the per-instruction averages (5.0 bytes for instructions
    only, 21.8 with memory and register records, about 39 for a full-operand STF
    trace) use an instruction mix I assumed. Only the per-class byte sums are
    exact.
  - Interrupt row: I didn't verify whether Spike resets its commit log before an
    interrupt, which affects the interrupt row of the byte table.
  - Unverified figures: every number tagged [E] needs measuring in
    UATF-03/UATF-06. Section 8 lists what each must measure.

  A notes file appeared at the repo root during the run that I didn't create; I
  left it alone.

## My Assessment

❯ tell me what was accomplished                                                 

● I completed the STF half of the trace format survey, P_UATF-01. It's analysis
  from source only, as the task required: nothing was run or measured, nothing
  under ext/ was changed, and nothing is committed.

  What I produced
  - misc/uatf_survey_stf.md (DRAFT, about 1,050 lines). It covers the nine
    requirements in order, with a one-page summary first:
    a. Every STF record type, with field widths, when it's written and whether
       it's required.
    b. What STF can carry against each criterion, side by side with what
       Spike-STF actually writes.
    c. Byte counts, record by record, for the 13 instruction classes you asked
       for.
    d. How Condor's Spike-STF drives the STF writer.
    e. How compression, threading, the chunk index and seeking work.
    f. The write and read call paths, with call counts per record.
    g. A verdict on each of H1-H10, backed by file:line references.
    h. Twelve ways a new format could beat STF, each with an estimated gain, its
       cost, and what UATF-03 and UATF-06 must measure to confirm it.
    i. Sources. Every number is tagged as exact, derived or estimated.
  - The RESULTS block in prompts/P_UATF-01.md. One verdict line per hypothesis,
    the RVA23 content STF can't carry, my assumptions, and the work left for
    later. The HEADER and DISCUSSION blocks are unchanged.

  What the analysis found
  - Verdicts: H2, H5, H7 and H9 are confirmed. H1, H3, H4, H6, H8 and H10 are
    partly confirmed with corrected figures. None is refuted.
  - Spike-STF output has errors:
    - It records CSR writes as integer registers numbered by the CSR address.
    - It records vector register writes as integer registers with value 0.
    - It never writes source registers, VLEN, vl/vtype, privilege mode or
      physical addresses.

    This is a fault in Condor's tracer, not in stf_lib.
  - RVA23 content STF can't carry:
    - vector masks;
    - which element or segment field an access belongs to;
    - the hypervisor V bit;
    - two-stage address translation;
    - wrong-path instructions;
    - an address without its data.
  - Where a new format could gain (estimates):
    - Reading 5-15x faster at the library level, because STF builds a separate
      object for every record.
    - Files 2-5x smaller than STF compressed at its default zstd level 3. About
      42% of Spike-STF's memory-plus-register bytes can be derived from the
      opcode or are duplicates.
    - Writing 2-5x faster at the library level, but only about 1.1-2x end to end
      with Spike.
  - Index rewriting: the compressed STF writer rewrites its whole index after
    every chunk. That's negligible for SimPoint-sized traces, but about 1.2 GB
    at 1 billion instructions.

  Still open
  - All estimated figures need measuring in UATF-03 (STF baseline) and UATF-06
    (uatf benchmark).
  - I didn't verify whether Spike resets its commit log before an interrupt,
    which affects one row of the byte table.

## Claude.ai Assessment

Verdict: accept. The work is thorough, well sourced, and stays inside what the
  task allowed. I'd mark P_UATF-01 complete once the points below are recorded.

  What I checked myself

  - The file is ASCII, 80 columns, and has the required header block. Everything
    is cited as file:line and tagged as exact (from source), derived, or
    estimated.
  - Five source claims, against the actual code:
    - Index rewrite after every chunk: stf_compressed_ofstream.hpp:195-221
      writes the whole index after each chunk. Confirmed.
    - New thread per chunk: a std::async task per chunk with at most one in
      flight (:136-151). Confirmed.
    - CSR and vector writes typed as integer registers: stf_tracer.h:676-688
      decides the type from bit 0 of the key only. Confirmed.
    - Vector values written as 0: vector_unit.cc:95-97 logs {0, 0}. Confirmed.
    - vl/vtype never reach the trace: they are set with write_raw, which Spike
      does not log (vector_unit.cc:26-89). Confirmed. There is also no VLEN
      record; the code has a "TODO" at stf_tracer.h:778.
  - The arithmetic checks out:
    - 5.0 B/inst for the base mode.
    - 189 B for the unit-stride vector load and 741 B for the segment load.
    - About 12 n² bytes for the index rewrites (12 MB at 1e8 instructions, 1.2
      GB at 1e9).
  - Scope: only the two allowed files changed. The Condor branch was read with
    git show, never checked out.
  - P_UATF-02 now passes the validator.

  Most important finding: tracer defects versus format limits

  Many of the "STF gaps" are bugs in Condor's tracer, not limits of the STF
  format:
  - no source registers;
  - CSR and vector writes labelled as integer registers;
  - vector values written as 0;
  - no VLEN, vl/vtype or privilege mode.

  The survey separates these into two columns, which is right. The consequence
  matters, though:
  - uatf beats Spike-STF on content mostly because ua-spike will have a correct
    writer, not because of the format.
  - The compression and file I/O comparison must therefore be like for like: the
    same content in both. Otherwise uatf "wins" partly by writing what Condor
    drops.
  - UATF-03 and UATF-06 need that rule stated. It belongs in the P_UATF-02
    determination too.

  Format limits that are real and matter for RVA23

  STF cannot carry any of these:
  - an address without its data;
  - masks, element index, segment field, or stride;
  - the virtualization (V) bit, so no hypervisor guest/host distinction;
  - two-stage address translation;
  - wrong-path instructions.

  Unknown record types also break older readers, because records have no length
  field. These are the genuine format-level arguments for uatf.

  Weaknesses

  1. O1 and O4 overlap. The 1.7x for O1 (deriving record structure from the
     opcode) already includes the 2.0 B/inst of duplicated load values that O4
     claims. Added together they overstate the gain, and the "42% derivable"
     figure merges the two. P_UATF-02 must not stack them.
  2. The size gains are weakly grounded. The compressed-size figures (0.3-1, 3-6
     and 4-8 B/inst) and the 2-5x size gain rest on general zstd behavior over
     an assumed instruction mix. That is acceptable for an analysis-only task,
     but treat them as placeholders until UATF-03 measures them.
  3. The read-path speedup (5-15x) is the headline number. The reasoning is
     sound: about ten calls per record against a few loads and stores. But it is
     the claim most likely to be quoted, and it needs the profile split O9
     already lists for UATF-03.
  4. stf_spec was not consulted, so where the library and the published spec
     differ is still open. P_UATF-02 has web access and could close it in a line
     or two.
  5. Unverified: whether Spike clears its commit log before an interrupt. It
     only affects one table row.
  6. The interrupt "fake" opcode. Spike-STF writes a 0x0000 opcode for
     interrupts and fetch faults, and it counts as an instruction. That inflates
     instruction counts and chunk sizes, and would mislead a performance model
     reading the trace. It is mentioned in the survey but deserves a line in
     RVA23 risks.

  Housekeeping

  - Resume sha: the field holds a session UUID, not a git SHA, which pushes
    header line 17 past 80 columns. If the UUID is intended, rename the field or
    widen the column in the template; otherwise /cntx needs fixing.
  - Status: the box is still unchecked. That's yours to set.
  - Your console paste brings in 5 non-ASCII characters (the prompt and bullet
    glyphs) and the long run-time line 495. That's the DE section and not the
    IA's output; strip them if you want the file strictly ASCII.

## Follow-on Actions
- [ ] Add to P_UATF-02:
  - compare like for like (the same content in both formats);
  - don't stack overlapping gains such as O1 and O4;
  - check stf_spec against stf_lib.
- [ ] In UATF-03 (STF baseline measurement), state the Spike-STF mode used (M
  is the default) and record per-record-type byte counts. Those counts are
  needed to test O1 to O4.
- [ ] Add the Condor tracer defects as known content errors ua-spike must not
  inherit; candidate input to SPIKE-08 (the ua-spike specification).
- [ ] Resolve the Resume sha field (format or name).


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
I analyzed STF (stf_lib da90b0d) and Condor Spike-STF (ua-spike
origin/vendor/condor-devel 23ac1a9) from source only. Nothing was run
or measured. The report is misc/uatf_survey_stf.md, covering
requirements 1-9.

Hypothesis verdicts:
- Confirmed: H2, H5, H7, H9.
- Partly confirmed, with corrected figures: H1, H3, H4, H6, H8, H10.
- Refuted outright: none.

Main findings:
- Reading is the largest opportunity: per-record objects, factory,
  cache and record map. The estimated library-level gain is 5-15x.
- Spike-STF writes fewer and partly wrong records:
  - no source operands;
  - CSR and vector writes typed as INTEGER registers;
  - vector values written as 0;
  - no VLEN, vl/vtype or privilege mode.
- The .zstf writer rewrites the whole chunk index after every chunk,
  about 12 n^2 bytes over a run of n chunks.

## Test Matrix (testbench sessions only, omit otherwise)
Not applicable: survey task.

## What was delivered
- misc/uatf_survey_stf.md (STATUS DRAFT):
  - a one-page summary;
  - section 1: record inventory for all 30 descriptors with field
    widths, plus the .zstf container layout;
  - section 2: STF content against each criterion, for both the STF
    format and Spike-STF output;
  - section 3: record-by-record byte sums for the 13 requested
    instruction classes in four Spike-STF modes;
  - section 4: how Spike-STF drives the writer;
  - section 5: chunking, zstd settings, threading, index and seek;
  - section 6: per-record write and read call paths with counts;
  - section 7: H1-H10 verdicts with file:line evidence;
  - section 8: twelve opportunities, each with gain, cost and what
    UATF-03/UATF-06 must measure;
  - section 9: sources.
- This RESULTS block.

## Test Case Results
- H1 partly confirmed: tag, zstd-3 and independent 100k chunks hold.
  Chunks count marker records, and some fields are variable-length.
- H2 confirmed: 5/3, 12, 14, 9 and 9 bytes. Vector registers are
  12 + 8 x (VLEN/64 - 1).
- H3 partly confirmed: 64 B for 2 sources + 1 destination. A real load
  is 52 B; Spike-STF writes 28 or 40 B.
- H4 partly confirmed: true for the STF format (about 66% of register
  bytes). Zero for Spike-STF, which writes no sources.
- H5 confirmed: an opcode for every dynamic instruction, PC implied.
- H6 partly confirmed: the write is per record, not per field. A load
  is 12 fwrite_ calls and 25 dispatches, not 15.
- H7 confirmed: one new std::async thread per chunk, one chunk in
  flight.
- H8 partly confirmed: objects are recycled from a thread-local cache,
  and each record is one virtual packed read plus a virtual descriptor
  read.
- H9 confirmed: one thread, one chunk ahead; chunks are independent
  frames.
- H10 partly confirmed: my estimate is 2-5x smaller with values (2-4x
  instructions only), write 2-5x at the library level, read 5-15x.

## Assumptions made not explicit in the prompt
- Average bytes per instruction use an assumed RV64GC instruction mix
  (misc/uatf_survey_stf.md section 2.3), tagged [E]. Only the
  per-class sums are exact.
- The vector examples use VLEN 256, SEW 32, LMUL 1, vl 8, no mask, and
  nf 4 for the segment load.
- "Trap" means a U-to-S ecall. Its CSR record count comes from Spike's
  take_trap.
- The Spike-STF modes are base, M (memory records), R (register
  records) and M+R. The run-spike-stf.sh default is M.

## Decisions made not explicit in the prompt
- I cited Spike files on the condor-devel branch beyond the three
  named (decode_macros.h, csrs.cc, vector_unit.cc, mmu.cc,
  processor.cc, execute.cc, v_ext_macros.h). They were needed to show
  what the commit log feeds the tracer. All were read with git show;
  nothing was checked out.
- I cited the system zstd.h (v1.4.8, line 95) for the default level 3.
  The build in ext/stf_lib/release links it (read only).
- I did not use the web. stf_spec is mentioned only as a pointer.

## RVA23 compliance risks and gaps noticed
What STF cannot carry:
- Vector masks, except as a full-VLEN v0 source register.
- Element index, segment field, EEW and stride for vector accesses.
- The vl trim on a fault-only-first load, except as a CSR register
  record.
- The V bit (VS/VU versus HS/U). MODE_CHANGE has only U/S/H/M.
- Two-stage (G-stage) translation. A page walk is one PTE list.
- A physical address per access. PAs exist only through page walks.
- Addresses without data. MEM_CONTENT must follow MEM_ACCESS.
- Wrong-path instructions.

Additionally missing from Spike-STF output:
- VLEN, vl/vtype and vstart.
- Vector register values (written as 0).
- Privilege mode.
- Trap tval/epc (event content is a {0} placeholder).
- The extension set (ISA_EXTENDED is not written).
- Source operands.
- CSR and vector writes are written as INTEGER registers.
- The physical-address feature bit is set although no PAs are written.

## Deferred Work
- All figures tagged [E] need measurement in UATF-03 and UATF-06.
  Section 8 lists what each must measure.
- The STF spec (github.com/sparcians/stf_spec) was not compared
  against stf_lib behavior.
- Not verified: whether Spike resets its commit log before an
  interrupt (it affects the interrupt row in section 3).

## Other Notes
- The Spike-STF register mislabeling is a defect in the Condor tracer,
  not in stf_lib. ua-spike should not inherit it.
- stf_assert is compiled into release builds
  (stf-inc/stf_exception.hpp:253-267). It costs time on every record
  on both the write and read paths.

## Files Modified
- misc/uatf_survey_stf.md
- prompts/P_UATF-01.md

:: RESULTS:END ::

=============================================================
:: CONTEXT:START ::
# Context Report

Compactions: 0
Run time: 14m.40s active, 14m.39s wall (2026-11-30T13:03:07Z -> 2026-11-30T13:17:47Z, /run P_UATF-01, ended at the end marker)

## Context Usage

Model: claude-opus-5-5
Tokens: 325.4k / 1m (33%)

### Estimated usage by category

| Category                  | Tokens | Percentage |
|---------------------------|--------|------------|
| System prompt             | 3.1k   | 0.3%       |
| System tools              | 20.8k  | 2.1%       |
| MCP server instructions   | 749    | 0.1%       |
| MCP tools (deferred)      | 5.6k   | 0.6%       |
| System tools (deferred)   | 26.9k  | 2.7%       |
| Memory files              | 1.6k   | 0.2%       |
| Skills                    | 6.4k   | 0.6%       |
| Messages                  | 292.7k | 29.3%      |
| Free space                | 641.6k | 64.2%      |
| Autocompact buffer        | 33k    | 3.3%       |

### Other MCP tools, by server

| Server                    | Tools | Tokens if all were loaded |
|---------------------------|-------|---------------------------|
| claude_ai_Claude_Docs     | 8     | 2.3k                      |
| claude_ai_Gmail           | 2     | 541                       |
| claude_ai_Google_Calendar | 2     | 564                       |
| claude_ai_Google_Drive    | 2     | 554                       |
| easel                     | 1     | 1.6k                      |

### Memory files

| Type    | Path                                      | Tokens |
|---------|-------------------------------------------|--------|
| Project | ua-perf/CLAUDE.md                         | 1.6k   |
| AutoMem | ~/.claude/projects/.../memory/MEMORY.md   | 53     |

### Skills

| Skill            | Source         | Tokens |
|------------------|----------------|--------|
| dataviz          | Built-in       | ~480   |
| code-review      | Built-in       | ~410   |
| claude-api       | Built-in       | ~390   |
| docs             | claude.ai sync | ~340   |
| google-workspace | claude.ai sync | ~330   |
| pptx             | claude.ai sync | ~330   |
| xlsx             | claude.ai sync | ~320   |
| computer-use     | claude.ai sync | ~320   |
| docx             | claude.ai sync | ~320   |
| built-in-browser | claude.ai sync | ~290   |
| and 25 more      |                | ~2.9k  |
:: CONTEXT:END ::
