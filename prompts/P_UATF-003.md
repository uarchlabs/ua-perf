<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
=============================================================
# Task Header
=============================================================
:: HEADER:START ::

| Field        | Value                   | Notes                    |
|--------------|-------------------------|--------------------------|
| Task ID      | P_UATF-003              |                          |
| Date         | 2026.11.30              |                          |
| Module       | uatf                    |                          |
| Run time     | 16m.58s                 |                          |
| Ctx %        | 5%                      |                          |
| Model        | claude-opus-5-5         |                          |
| Resume sha   | 11a553cd-d0cb-4b38-9ae5-3cfee8a994ed |                          |
| PA session   | 001                     |                          |

Task:   [ ] experiment  [x] implementation  [ ] debug
        [ ] cleanup     [ ] testbench       [ ] verification
Mode:   [x] automated   [ ] manual          [ ] interactive
Status: [ ] in-progress [ ] complete        [x] abandoned

# Task Overview

uatf specification v1, draft. Write the uarchlabs trace format
specification from the two trace format surveys and the decisions
already made. uatf replaces STF; it must carry the content STF carries
and be at least 10% smaller at equal content, with read and write no
slower. Choices the DE has not made are listed with options and a
recommendation, not decided.

:: HEADER:END ::

=============================================================
:: DISCUSSION:START ::
=============================================================

# Results Discussion

## Claude.code Console Output

I wrote the draft spec misc/uatf_spec_v1.md (1687 lines, STATUS DRAFT) and
  filled in the RESULTS block of prompts/P_UATF-003.md. On paper the hypothesis
  holds in all three content modes, but every figure is an estimate and nothing
  was measured.

  The design:
  - File layout: a 64-byte header, then metadata, then self-contained chunks of
    2^20 instructions per hart, each with a state snapshot and up to 24
    separately compressed zstd-3 streams. The index and footer are written once,
    at close; if the writer crashes, a forward scan rebuilds them.
  - Encodings: stored once per instruction address per chunk, together with info
    the writer computes (control-flow class, memory access template, register
    operands). A reader therefore needs no RISC-V decoder.
    values are carried. The writer checks each derivation and writes an explicit
    override when one is wrong, so nothing is lost.
  - Addresses and values: addresses that can't be derived are stored as the
    difference from a stride prediction. Values are stored against a
    per-instruction last-value prediction, whichever of exact, XOR, delta or raw
    is shortest.
  - Rare items: traps, interrupts, privilege changes and similar go in an event
    stream. Every event, stream and metadata item has a length and a "may
    ignore" bit, so older readers can skip what they don't know. Section 7.2
    walks a v1 reader through skipping the reserved wrong-path kind byte by
    byte.

  Estimated compressed size versus zstd-3 STF at equal content (bytes per
  instruction):
  Mode  uatf         STF      uatf/STF (best-central-worst)  <=90%?
  base  0.03 - 0.15  0.3 - 1   3% - 14% - 50%                met
  M     1.3  - 1.9   3   - 6  22% - 36% - 63%                met
  M+R   1.7  - 2.5   4   - 8  21% - 35% - 63%                met
  "Worst" pairs uatf's high estimate with STF's low one. Read and write are also
  estimated faster than STF, not slower.

  The main risk is the data values. If load, store and register values don't
  compress in either format, the 10% threshold fails only if zstd-3 already
  shrinks STF's opcodes, targets, tags and addresses below about 0.6–1.0 bytes
  per instruction in M mode. UATF-03 step B2 measures exactly that split.

  Decisions for you: the spec lists 19 open decisions (D1–D19) in section 2,
  each with options, estimated size and speed effects, and a recommendation that
  the spec body already uses. The ones that most shape the format are:
  - D1: store writer-computed instruction info rather than making the reader
    decode.
  - D2: chunk size of 2^20 instructions.
  - D4: derive only architecturally fixed values, not simple ALU results.
  - D17: how the converter fixes the Spike-STF register defects.
  - D18: "without loss" means semantic equality, not a byte-exact round trip
    back to STF.

  Neither file is committed. I did not touch planning/ua_perf_roadmap.md, but
  git status now shows it changed in the working tree as well as staged (MM), so
  it was edited during the run, presumably by you.

## My Assessment

I will review the specication and update this section when complete

> is the spec actionable ? can C++ be written from this specification:

For the most part yes, but not quite yet. Someone could write a C++ reader and
  writer from most of the spec, but a few gaps would force them to guess, and
  guessing is how two readers end up disagreeing. I re-read sections 3, 5 and 8
  to check this.

  Specified fully enough to code from:
  - File layout: every fixed field has an exact offset and width, little-endian.
    ULEB, zigzag, CRC32C and bit-packing order are all defined.
  - Chunk directory and stream catalog: stream kinds, codec bytes, item counts,
    CRCs and how to skip unknown kinds.
  - Event format: every event kind's payload is laid out byte by byte.
  - Static record: bit-level layout, including the memory, operand, derive and
    vset fields.
  - Predictors and value coding: table sizes, initial values, update rules, and
    the rule for picking the value encoding, including ties.
  - Decoding order: the reader algorithm in 8.2 is normative and gives the order
    streams are consumed. The writer order in 8.3 matches it.
  - Seeking and crash recovery: both are written as step-by-step procedures.

  Gaps that would block or split implementations:
  1. The jalr offset is missing from the static record. Under REG_X the spec
     derives the target as (x[rs1] + imm) & ~1, but the record's target field
     exists only for BRANCH and JAL. The reader is supposed to need no decoder,
     so it has nowhere to get imm from. This is a real bug in the format.
  2. Two table indexes are never stated. For the branch counters and the scalar
     address stride table, the spec gives the size (2^12) but not the index.
     slot(pc, 12) is the obvious reading, but this has to be written down,
     because the writer and reader must match bit for bit.
  3. There is no per-instruction table for the writer. The writer must work out,
     for every RVA23 opcode, the control-flow class, push/pop hints, memory
     descriptor, operand list (including vector register groups), derive code
     and which flags it may set. The spec defines how each of these is encoded,
     but leaves it to aspenapi to say which value each opcode gets. A writer
     that gets one wrong still produces a valid file, because the self-check
     emits an override, but the file grows and two writers produce different
     bytes. This is the biggest piece of writer work, and the spec doesn't cover
     it.
  4. There are no worked examples or test vectors. Section 7.2 shows one event
     hex dump. There is no example of a complete chunk and no golden file, so a
     first implementation can't check itself against anything.
  5. The CSR model is thin. "CSR known" and the handling of aliased views
     (sstatus as a view of mstatus, sip/mip) are not defined. The format stays
     correct because the writer mirrors the reader and falls back to explicit
     overrides. But someone has to decide whether the reader models these
     aliases, or the files will be bigger than estimated.
  6. Open decisions D1–D19 are not resolved. The spec body uses the recommended
     options, so code can be written now. If the DE picks a different option on
     D1, D2, D4 or D5, the static record layout, chunk size, which values are
     derived and the predictor parameters will change, and so will the code.

  What would make it ready to build from:
  - A short fix pass on the spec for items 1, 2 and 5. This is small: about a
    dozen lines.
  - A decision on D1, D2, D4 and D5 at least, since those set the layout and the
    predictor model.
  - A worked example: a few instructions in M mode turned into stream bytes,
    plus an appendix that either tabulates the per-instruction info or names
    aspenapi as the source.

## Claude.ai Assessment

 I've read the task file and the whole spec. I checked the layout arithmetic,
  the ASCII and width rules, and the two findings below against the STF survey.
  Here is my assessment.

  P_UATF-003 assessment

  Verdict: accept as a draft, but it needs a short fix pass before you approve 
  it for M1. All four fixed layouts add up (header 64, chunk header 64,
  directory entry 32, index entry 48, footer 48). Every requirement 1-9 is
  covered in the required order. The spec file is ASCII and fits 80 columns. The
  19 open decisions each have options, effects and a recommendation, and the
  spec body marks where it uses them. The skip-the-wrong-path walkthrough in
  section 7.2 is concrete and correct.

  Things to fix before approval:

  1. Register state is all or nothing per file, which breaks converted STF
     traces. Section 5.12 says a register file missing from the snapshot is
     unknown for the whole chunk, and every derivation that uses it is off.
     - Spike-STF writes initial X and F state only at region start under R, and
       never vector registers or CSRs (STF survey, around line 531).
     - So a converted STF trace never has V state in any snapshot. Vector store
       data, merging loaded elements into vd, and the mask from v0 would be
       coded rather than derived for the entire trace, even though STF's own
       records reveal each register's value.
     - The fix is a per-register "known" bitmap in the snapshot, plus a rule
       that a register becomes known when it is written or when a REGR event
       gives its value.
     - This matters for the gate: M2 passes if converted STF traces meet the
       threshold, so converted traces are exactly what will be measured.
  2. Spike-STF's vstart record on every vector instruction isn't mapped. I found
     this in the earlier P_UATF-02 review and it was never applied. Section 5.9
     already resets vstart to 0 after each vector instruction, but the STF
     mapping in section 9 doesn't say these records become a checked derivation.
     A converter following section 9 literally would emit a REGX event (about 5
     B) for every vector instruction. Section 9 needs one line for it.
  3. Hart ID widths disagree. The chunk header and decoded structure use u16;
     the HARTS and START metadata use u32. Pick one, or state that the chunk
     field is an index into the HARTS list.
  4. Task IDs are stale. The spec cites "UATF-03 B2" and "UATF-06 U2-U4" (lines
     60, 1302, 1339), and the RESULTS block does too. In the roadmap these are
     P_UATF-007 (STF baseline) and P_UATF-008 (converter and benchmark).

  Design concern for you to decide: complexity versus bytes. The spec's own size
  breakdown for M mode is roughly:

  value payloads   0.9 - 1.14 B/inst
  address resid.   0.3 - 0.45
  value headers    0.1 - 0.17
  inst + flow      0.03 - 0.15

  - D5 (mirrored branch, return-stack and trap-stack predictors) saves bytes
    only in the last line, a few percent of M. Every reader and writer must then
    mirror those tables bit for bit, and one bug throws the whole chunk out of
    step. Base mode already sits at 3-50% of STF without help.
    - My recommendation: drop the branch counters (D5 option a: raw taken bits
      plus target deltas), keep the stride table for addresses, and maybe keep
      the return stack. That is a different call from the spec's recommendation.
  - D4 and the register model are worth their cost under R, because derived
    addresses and store data are real savings.
  - But read speed is now a real risk. The 3-10x estimate came from the survey's
    comparison with STF's object path. This reader keeps a register model,
    merges vector loads and decodes every value against a prediction. The spec's
    "no slower" claim rests on less than it suggests.

  Estimates. Every size figure is an estimate on both sides. The worst case, 63%
  of STF in M and M+R, still clears the 90% threshold. The stated failure
  condition is the right thing to measure first: zstd-3 shrinking STF's
  non-value bytes below about 0.6 B/inst would sink it. That makes P_UATF-007's
  byte split by record kind the first measurement.

  Minor:
  - The task header Status has no box checked.
  - The console output pasted into DISCUSSION has a dropped line (line 57 starts
    mid-sentence) and two non-ASCII dashes (lines 80 and 83).
  - The /cntx lines (17 and 391) are over 80 columns; that's the tool's output,
    not the IA's.

  Recommended next step: a small fix task, P_UATF-003a, for items 1-4. Settle D5
  and D18 at the same time if you have views; otherwise approve the rest as is.
  I can write P_UATF-003a if you want it.

The PA's subsequent assessment of the IA response to 'is the spec actionable'

No, my list covered only part of it. The IA found one real format bug that I
  missed. Here is each of its items checked against the spec text:

  IA item                    Valid?   In my list?       Where it belongs
  -------------------------  -------  ----------------  ---------------------
  1 jalr imm missing         yes, bug no (I missed it)  P_UATF-003a
  2 table indexes unstated   partly   no                P_UATF-003a (1 line)
  3 per-opcode info table    yes      no                spec names source;
                                                        table in P_UATF-006
  4 worked example / vectors yes      no                example: P_UATF-003a
                                                        golden files: -006
  5 CSR model thin           yes      partly (item 1)   P_UATF-003a
  6 D1-D19 unresolved        yes      yes (D5, D18)     DE decision

  1. jalr offset: a real bug. Section 5.4 derives the target as (x[rs1] + imm) &
     ~1. But the static record carries an offset only for BRANCH and JAL
     (section 5.3), and the derive field holds a constant only for the IMM and
     PCREL codes. A reader without a decoder therefore can't compute any jalr
     target under REG_X. The fix is to store the offset for flow JALR as well.
     That costs about 1-2 B per static jalr per chunk, which is negligible.
  2. Table indexes: overstated. Section 5.1 already says every predictor or
     table is indexed by slot(pc, b), with b from MODEL. So the branch counters
     and stride table are covered by that general rule. Repeating the index at
     each table is still cheap and removes doubt, so it's worth one line.
  3. Per-opcode table: real, but it isn't spec text. The table that says which
     flow class, mem descriptor, operand groups and derive code each RVA23
     opcode gets is generated data, and aspenapi is where it comes from. The
     spec should:
     - name aspenapi (at a pinned version) as the source;
     - state the rules for the hard cases: PUSH/POP is already stated, but the
       rules for picking group codes for narrowing, widening and mask-producing
       ops are not.

     Generating and checking the table itself is library work in P_UATF-006. The
     IA is right that a wrong entry costs size, not correctness.
  4. Worked example: real. A few instructions in M mode turned into stream bytes
     would catch ambiguities like item 1 before any code exists, so it belongs
     in the spec fix. Golden files need a working writer, so they belong in
     P_UATF-006.
  5. CSR model: real, and it is the same problem as my item 1. Both come down to
     the reader's register model having no definition of which values are
     known. One fix covers both:
     - a per-register "known" bit, including for CSRs;
     - a definition of when a register becomes known;
     - a rule for aliased views (sstatus/mstatus, sip/mip, sie/mie). The choice
       is between modelling the aliases and requiring REGX for them; I recommend
       modelling those three pairs.

     Counter CSRs are already excluded. The IA's "about a dozen lines" is low;
     this is the largest edit in the fix.
  6. Open decisions: agreed. D1, D2, D4 and D5 set the record layout and the
     predictor model. My earlier recommendation to drop the branch counters (D5
     option a) still stands. If you take it, the fix task removes them from the
     spec.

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
P_UATF-003

## Context Loaded
@misc/uatf_survey_stf.md
@misc/uatf_survey.md

## Context Comments
misc/uatf_survey_stf.md is the STF reference: record inventory (section
1), content (section 2), byte costs (section 3), write and read paths
(section 6), opportunities O1-O12 (section 8), and its corrections
(section 10). misc/uatf_survey.md gives the comparison with other
formats, the content inventory (section 4), the determination and the
ranked techniques (section 17), new techniques N1-N10, and the RVA23
gaps. Use them as the evidence base; do not redo the surveys.

## Hypothesis

A trace format that carries STF's content, derives what the
instruction encoding already implies, separates fields into streams
before compression, and decodes into a fixed per-instruction structure
is at least 10% smaller than zstd-3 STF at equal content and no slower
to write or read.

## Background

ua-perf is the uarchlabs RISC-V RVA23S64 performance model. Its trace
mode reads uatf files. uatf replaces STF (sparcians stf_lib). The two
surveys found that STF stores an opcode per dynamic instruction, a
64-bit target per taken branch, a tag per record and raw 64-bit
addresses and values in one compressed stream, and that its reader
builds an object per record. They estimate uatf gains of 1.3-2.5x in
size with memory records and 3-10x in read speed, all to be measured.

## Binding Previous Decisions

- Target ISA: RVA23S64, including the V extension.
- uatf v1 carries the correct path only. It reserves a wrong-path
  record kind that v1 readers skip (TD-01).
- Justification threshold: uatf is at least 10% smaller than zstd-3
  STF at equal content (uatf <= 90% of STF size), with read and write
  no slower.
- Equal content: everything STF can carry for an RV64 instruction
  trace must be representable in uatf, so that an STF trace converts
  to uatf without loss. STF transaction (bus protocol) traces are out
  of scope.
- Size and speed figures in the spec are estimates, tagged as such.
  Measurement comes later.

## Specific Requirements

1. File structure. Specify the file layout: header, chunks, index and
   footer, with byte order (fixed, not host), field widths, magic and
   version. Specify how a reader finds a chunk by instruction number
   and what state is available at a chunk start.

2. Content. Specify how each item is represented, for every item STF
   can carry (misc/uatf_survey_stf.md section 1.2 and 2), at least:
   PC and instruction encoding; control flow (taken, not taken,
   targets, direct and indirect); register numbers and values, source
   and destination, integer, FP, vector and CSR; memory accesses with
   address, size and data; exceptions, interrupts and trap entry and
   return; privilege mode; process and hart identity; vector state
   (VLEN, vl, vtype, vstart) and vector element accesses; page table
   walks and physical addresses; trace metadata (generator, ISA
   string, comments). State which items are required and which are
   optional, and how a reader knows which optional items a file holds.

3. Encoding. For each content item, specify the encoding and say which
   technique from the surveys it uses (O1-O12, N1-N10) and why.
   Instruction encodings stored once per static instruction, not per
   dynamic instruction, unless an open decision says otherwise.

4. Compression. Specify the codec, its settings, the chunk size, and
   whether fields are compressed as separate streams. Give the
   estimated size per instruction for the instruction classes of
   misc/uatf_survey_stf.md section 3, in the base, M and M+R content
   modes, next to the STF figure, tagged as estimates.

5. Extensibility. Every record or stream kind an older reader does not
   know must be skippable without understanding it. Specify how. Show
   that the reserved wrong-path kind is skipped by a v1 reader.

6. Reader and writer model. Specify the decoded per-instruction
   structure a reader produces and the order of fields a writer
   emits, enough for a library to be written from the spec. Do not
   write the library.

7. STF mapping. A table mapping every STF instruction-trace record to
   its uatf representation, so a converter can be written from it.

8. RVA23 gaps. For each item misc/uatf_survey.md lists as carried by
   no surveyed format (vector element index and segment field, mask,
   fault-only-first element, V bit, two-stage translation, trap CSRs
   with cause, vstart and vxrm/vxsat), give options for carrying it in
   v1 or reserving it for later, with a recommendation.

9. Open decisions. A numbered list of every choice the DE must make,
   each with the options, the size and speed effect of each as an
   estimate, and a recommendation. The spec body uses the recommended
   option and marks where it depends on an open decision.

## Constraints

- Specification only. No code, no library, no converter, no
  measurements.
- Do not modify misc/uatf_survey_stf.md or misc/uatf_survey.md.
- Do not modify anything under ext/.
- Do not write to planning/, pa_handoffs/, templates/ or CLAUDE.md.
- No web access is needed.
- Do not commit. The DE commits.
- ASCII only, 80-column lines.
- Use "performance model", not "timing model".

## Deliverables

1. misc/uatf_spec_v1.md: the specification covering requirements 1-9,
   with the standard SPDX header and FILE/SOURCE/STATUS/UPDATED/CONTACT
   block, STATUS DRAFT. Order: summary (half a page), open decisions,
   file structure, content, encoding, compression with size estimates,
   extensibility, reader and writer model, STF mapping, RVA23 gaps.
   It moves to the ua-tf repository when that exists.

2. The RESULTS block of this task file (prompts/P_UATF-003.md) filled
   in per the template. "Test Case Results" states, against the 10%
   threshold, the estimated size per instruction in the base, M and
   M+R modes versus STF. Leave the HEADER and DISCUSSION blocks
   unchanged.

:: PROMPT:END ::

=============================================================
:: RESULTS:START ::
=============================================================

## Summary
Wrote misc/uatf_spec_v1.md (DRAFT, 1687 lines), covering requirements
1-9 in the required order. The design uses per-hart self-contained
chunks of 2^20 instructions. Each chunk holds a snapshot and up to 24
separately compressed zstd-3 streams. The encoding and
writer-computed static info are stored once per PC per chunk.
Conditional branches and indirect targets are coded as misprediction
bits. Items the encoding or register state implies are derived, and
an override event covers any derivation that fails. Addresses are
stride residuals and values use a choose-smaller VC code. Rare items
go in a length-prefixed event stream with an "ignorable" kind bit.
Estimated sizes meet the 10% threshold in base, M and M+R. All
figures are estimates; nothing was measured.

## Test Matrix (testbench sessions only, omit otherwise)
Not applicable: specification task.

## What was delivered
- misc/uatf_spec_v1.md, sections:
  1 summary; 2 open decisions D1-D19; 3 file structure (header,
  metadata TLV, chunk header and directory, index, footer, seek,
  chunk-start state, crash recovery); 4 content (required/optional,
  CONTENT flags, item table, numbering); 5 encoding (value code,
  stream catalog, static records, control flow and predictors, event
  catalog, memory, data, register model and derivations, VCFG,
  privilege/context/harts, PA and PTW, snapshot, technique table);
  6 compression and size and speed estimates; 7 extensibility and
  wrong-path skip walkthrough; 8 decoded structure, normative reader
  algorithm, writer order; 9 STF record mapping; 10 RVA23 gaps.
- No code, library, converter or measurement.

## Test Case Results
Estimated compressed size, B/inst, against zstd-3 STF at equal
content (spec 6.3). All figures are [E]:

    Mode  uatf         STF      uatf/STF (best-central-worst)  <=90%
    ----  -----------  -------  -----------------------------  -----
    base  0.03 - 0.15  0.3 - 1   3% - 14% - 50%                met
    M     1.3  - 1.9   3   - 6  22% - 36% - 63%                met
    M+R   1.7  - 2.5   4   - 8  21% - 35% - 63%                met

- Worst case pairs uatf's high estimate with STF's low estimate.
- Before compression: base 0.05-0.26 vs 5.0, M 2.2-2.5 vs 13.1, M+R
  2.7-2.9 vs 21.8 B/inst [D on E].
- Per-class figures are in spec 6.2.
- Threshold risk: if value bytes are incompressible in both formats,
  the threshold fails only if zstd-3 compresses STF's non-value
  bytes to under about 0.6-1.0 B/inst in M (spec 6.3). UATF-03 B2
  decides this.
- Speed [E]: library write CPU 2-4x less, library read 3-10x faster,
  Spike end to end 1.0-2x. None is slower than STF. To be measured by
  UATF-06 U2-U4.

## Assumptions made not explicit in the prompt
- Spike's vector element accesses come out in element-major,
  field-minor order. Not verified in source. The canonical order is
  defined that way, and MEMX covers any other order.
- Value-code payload sizes (5.0 B for 8-byte data, 3.5 B for 4-byte
  data, 4.0 B for integer destinations) and a 50% stride-predictor
  hit rate. These are estimates, not survey figures.
- 2,000-20,000 distinct PCs per 2^20-instruction chunk.
- About 1.5% of instructions are indirect jumps, and about 0.08
  destinations per instruction come from LINK/IMM/PCREL/COPY.
- Per-stream zstd-3 ratios: CODE 2-3x, OB 2-8x, IND 1.5-2x, MADDR
  1.5-2.5x, VC headers 2-4x, VC payloads 1.0-1.3x.
- "Without loss" for STF conversion means semantic equality (D18).
- STF EVENT content words carry no defined meaning beyond what
  STF_ORIGIN's generator defines. Spike-STF's {0} placeholder is
  dropped.

## Decisions made not explicit in the prompt
All are listed as open decisions with a recommendation. The spec body
uses the recommendation:
- D1 static info in the code table, so the reader needs no decoder.
- D2 chunk size 2^20.
- D4 derivation limited to architecturally fixed values.
- D5 mirrored predictors with fixed table sizes.
- D6 choose-smaller value code.
- D7 per-hart chunks with an optional SCHED stream.
- D8 addresses without data allowed.
- D9 ACCR stream.
- D12 CRC32C per stream.
- D13 index written at close.
- D14 faulting instruction numbered, interrupt not numbered.
- D17 converter retypes Spike-STF register defects.
- D19 writer-checked derivations with override events.

Formatting choices not in the prompt:
- Little-endian fields.
- File magic 89 'UATF' 0D 0A 1A.
- Event kind bit 6 marks a kind as ignorable.
- Wrong-path reserved as event 0xC0, stream 0x0040 and content bit
  32.

## RVA23 compliance risks and gaps noticed
- Vector register group size is computed from vtype by group codes
  (LMUL, 2xLMUL, EMUL, nf x EMUL, nf). Narrowing ops and
  mask-producing ops need the writer to pick the right code. Every
  RVA23 V instruction class must be checked against these codes when
  the writer is built.
- Tail and mask agnostic behavior is declared per file (VEC_POLICY).
  An implementation that mixes the two policies would need REGX.
- Instruction encodings of 48 bits and longer are rejected in v1.
  RVA23 has none.
- Zacas conditional writes reuse the AMO class with a flag. The
  Zabha/Zacas operand widths need checking against aspenapi.
- Two-stage translation, the V bit, the mask, trap CSRs and vstart
  are defined in the format. ua-spike needs new hooks to supply them
  (SUR 13.2).

## Deferred Work
- Measurement: UATF-03 B1-B9 (STF baseline) and UATF-06 U1-U5.
- The wrong-path encoding (v2, TD-01).
- A full classification table from aspenapi to static records
  (flow, PUSH/POP, mem descriptor, group codes, derive codes) for
  every RVA23 instruction.
- Byte-plane transform (transform 1), lz4/xz codecs, and dictionary
  use: all reserved, not specified.
- A checker tool (spec 8.3) and the reference reader/writer library.

## Other Notes
- The spec moves to the ua-tf repository when that exists.
- No survey file, ext/ content, or planning/, pa_handoffs/,
  templates/ or CLAUDE.md file was modified. Nothing was committed.
- ASCII only and 80-column lines, both checked.

## Files Modified
- misc/uatf_spec_v1.md
- prompts/P_UATF-003.md

:: RESULTS:END ::

=============================================================
:: CONTEXT:START ::
# Context Report

Compactions: 1
Run time: 16m.58s active, 16m.58s wall (2026-11-30T21:00:11Z -> 2026-11-30T21:17:10Z, /run P_UATF-003, ended at the end marker)

Model: claude-opus-5-5
Tokens: 48.5k / 1m (5%)

Estimated usage by category

| Category                 | Tokens | Percentage |
|--------------------------|--------|------------|
| System prompt            | 3.3k   | 0.3%       |
| System tools             | 19.9k  | 2.0%       |
| MCP server instructions  | 749    | 0.1%       |
| MCP tools (deferred)     | 5.6k   | 0.6%       |
| System tools (deferred)  | 26.9k  | 2.7%       |
| Memory files             | 1.6k   | 0.2%       |
| Skills                   | 6.4k   | 0.6%       |
| Messages                 | 16.5k  | 1.7%       |
| Free space               | 918.5k | 91.8%      |
| Autocompact buffer       | 33k    | 3.3%       |

Memory files

| Type    | Path                                   | Tokens |
|---------|----------------------------------------|--------|
| Project | CLAUDE.md                              | 1.6k   |
| AutoMem | memory/MEMORY.md                       | 58     |
:: CONTEXT:END ::
