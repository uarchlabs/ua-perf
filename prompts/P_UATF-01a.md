<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
=============================================================
# Task Header
=============================================================
:: HEADER:START ::

| Field        | Value                   | Notes                    |
|--------------|-------------------------|--------------------------|
| Task ID      | P_UATF-01a              |                          |
| Date         | 2026.11.30              |                          |
| Module       | survey                  |                          |
| Run time     | 2m.32s                  |                          |
| Ctx %        | 11%                     |                          |
| Model        | claude-opus-5-5         |                          |
| Resume sha   | f051d367-0098-4039-9e7e-226fb4973fc2 |                          |
| PA session   | 001                     |                          |

Task:   [ ] experiment  [ ] implementation  [ ] debug
        [x] cleanup     [ ] testbench       [ ] verification
Mode:   [x] automated   [ ] manual          [ ] interactive
Status: [ ] in-progress [ ] complete        [x] abandoned

# Task Overview

Fix to P_UATF-01. P_UATF-02 found four errors in the STF survey
(misc/uatf_survey_stf.md), reported in the P_UATF-02 RESULTS block
under "Other Notes" and in misc/uatf_survey.md section 15. The DE has
checked corrections 1 and 2 against source. This task applies all four
to misc/uatf_survey_stf.md, with every statement that depends on them,
and nothing else.

:: HEADER:END ::

=============================================================
:: DISCUSSION:START ::
=============================================================

# Results Discussion

## Claude.code Console Output

I applied all four corrections from P_UATF-02 to misc/uatf_survey_stf.md. Each
  one checked out against the source, so none was rejected. Nothing is
  committed.

  #  Correction            Result     Source checked
  -  --------------------  ---------  ------------------------------------------
  1  vl/vtype under R      verified   condor csrs.cc:67-70, 1593-1597;
                                      vector_unit.cc:20-21, 75-89;
                                      v_ext_macros.h:1387
  2  ISA/IEM/FORCE_PC = R  verified   lib/stf_reader.cpp:17-20
  3  TRANSACTION 20+ B     verified   stf_record_types.hpp:2848, 2855,
                                      3066-3072; stf_clock_id.hpp:17
  4  spec vs library note  verified   stf_lib side only (reader, writer);
                                      spec side taken from uatf_survey.md s16

  - Correction 1 (vl/vtype): I fixed the Summary, the 2.1 CSR row, the 2.2
    fault-only-first and vl/vtype rows, the 4.3 CSR bullet, H4 and the O4 cost.
    Two details came out of checking the source:
    - The fault-only-first shortened vl is logged the same way, as register
      0xc20.
    - vtype is logged only when vsetvl* actually changes it.
  - Correction 2: I also removed the "R*" line from the table legend, because no
    row uses it now. The header-order note now lists the three records the
    reader requires.
  - Correction 4: The spec is not in the repo and I did not go to the web, so
    the spec side is taken from misc/uatf_survey.md section 16 rather than
    checked by me.
  - Corrections section: I added it as section 10. UPDATED already read
    2026-11-30, today's date, so I left it.

  New finding, not applied: with register records on (R), vstart (CSR 0x008) is
  also logged. Every vector instruction ends by writing 0 to it (VECTOR_END,
  v_ext_macros.h:242-243), which adds one 12-byte INTEGER record per vector
  instruction. The R-column costs for the vector rows in section 3 probably
  leave these out. I recorded this under "Other Notes" and did not edit the
  survey, because it is outside requirements 2-6.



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
P_UATF-01a

## Context Loaded
@misc/uatf_survey_stf.md
@prompts/P_UATF-02.md

## Context Comments
misc/uatf_survey_stf.md is the file to correct. In prompts/P_UATF-02.md
read only the RESULTS block, "Other Notes", items 1-4: those are the
corrections. misc/uatf_survey.md section 15 restates them; read it if
needed, do not edit it.

## Hypothesis

The four corrections from P_UATF-02 are right, and applying them,
with the statements that follow from them, makes misc/uatf_survey_stf.md
consistent with stf_lib da90b0d and Condor Spike-STF 23ac1a9.

## Background

misc/uatf_survey_stf.md is the STF reference for the uatf survey and
for the uatf requirements (roadmap UATF-002). P_UATF-01 claimed that
Spike-STF never writes vl/vtype because Spike sets them with write_raw,
which it said is not logged. P_UATF-02 showed that vl and vtype are
vector_csr_t, whose write_raw does log. Three smaller errors concern
the record table.

## Binding Previous Decisions

- Sources and commits are those of P_UATF-01: stf_lib at
  ext/stf_lib, commit da90b0d; Condor files read with
  `git -C ext/ua-spike show origin/vendor/condor-devel:<path>` at
  23ac1a9, no checkout.
- Analysis from source only; no measurements.

## Specific Requirements

1. Verify each correction against source before applying it, and cite
   the file:line used. If a correction turns out to be wrong, do not
   apply it; report it under "Other Notes".

2. Correction 1, vl/vtype. With register records (mode R), vsetvl*
   and any other vl or vtype write emit vl and vtype as INTEGER
   register records numbered by CSR address; without R they are
   absent. Fix every statement that depends on this, at least:
   - the Summary (Spike-STF content paragraph);
   - section 2.2, the "vl / vtype" row;
   - section 2.2, the "Fault-only-first" row: check whether the
     trimmed vl is logged the same way and state the result;
   - section 4.3, the list of what Spike-STF gets wrong;
   - section 7, H4;
   - section 8, O4 cost.
   Search the whole file for vl, vtype, vsetvl and write_raw so that
   no dependent statement is missed.

3. Correction 2, required header records. stf_lib's reader asserts
   ISA, IEM and FORCE_PC are present (lib/stf_reader.cpp). Mark all
   three "R" in table 1.2 and fix the header-order note if it differs.

4. Correction 3, TRANSACTION size. State the minimum record size from
   the packed layout in stf-inc/stf_record_types.hpp, plus protocol
   data, in table 1.2.

5. Correction 4, spec versus library. Add a note to table 1.2 that
   the published STF spec marks COMMENT, PROCESS_ID_EXT, INST_REG and
   INST_MEM_ACCESS mandatory while stf_lib treats them as optional,
   and refer to misc/uatf_survey.md section 16.

6. Corrections record. Add a final section "Corrections" to
   misc/uatf_survey_stf.md listing each change: what was wrong, what it
   now says, the source, and "P_UATF-01a". Set UPDATED to the date of
   the change.

## Constraints

- Change only what requirements 2-6 need. Do not rewrite, reorganize
  or extend the survey otherwise. Leave other findings as they are,
  even where you would phrase them differently.
- Do not edit prompts/P_UATF-01.md or prompts/P_UATF-02.md, or
  misc/uatf_survey.md.
- Do not modify anything under ext/. No checkout of the Condor branch.
- No web access is needed.
- Do not write to planning/, pa_handoffs/, templates/ or CLAUDE.md.
- Do not commit. The DE commits.
- ASCII only, 80-column lines.
- Use "performance model", not "timing model".

## Deliverables

1. misc/uatf_survey_stf.md with corrections 1-4 applied and the
   Corrections section added.

2. The RESULTS block of this task file (prompts/P_UATF-01a.md) filled
   in per the template. "Test Case Results" gives, per correction,
   verified or rejected, with the file:line used, and the list of
   places changed. Leave the HEADER and DISCUSSION blocks unchanged.

:: PROMPT:END ::

=============================================================
:: RESULTS:START ::
=============================================================

## Summary
All four P_UATF-02 corrections were verified against source and applied
to misc/uatf_survey_stf.md, with the statements that depend on them. A
"10. Corrections" section records each change. None was rejected. One
new related finding (vstart is also logged under R) is reported below
and was not applied, because it is outside requirements 2-6.

## Test Matrix (testbench sessions only, omit otherwise)
Not applicable: survey correction task.

## What was delivered
- misc/uatf_survey_stf.md: corrections 1-4 applied; section 10
  "Corrections" added. UPDATED was already 2026-11-30 (today) and is
  unchanged.
- This RESULTS block.

## Test Case Results
Correction 1, vl/vtype: VERIFIED.
- vl and vtype are vector_csr_t with mask 0
  (condor:riscv/vector_unit.cc:20-21).
- vector_csr_t::write_raw calls basic_csr_t::unlogged_write, then
  log_write (condor:riscv/csrs.cc:1593-1597); basic_csr_t returns true
  (csrs.cc:82-85). log_special_write logs key (addr<<4)|4 when STF
  commits are enabled (csrs.cc:67-70).
- set_vl writes vtype only when it changes (vector_unit.cc:32, 75-77)
  and vl except for rd=x0,rs1=x0 (vector_unit.cc:82-90).
- emit_register_records types key bit 0 = 0 as INTEGER, number = key>>4
  (condor:riscv/stf_tracer.h:679-686). CSR_VL 0xc20, CSR_VTYPE 0xc21
  (condor:riscv/encoding.h:3817-3818).
- Fault-only-first: the trim is P.VU.vl->write_raw(i)
  (condor:riscv/v_ext_macros.h:1387), so it is logged the same way.
  vtype is not written by the trim.
- Places changed: Summary (Spike-STF content); 2.1 "CSR side effects"
  row; 2.2 "Fault-only-first" row; 2.2 "vl / vtype" row; 4.3 CSR
  bullet; H4; O4 cost. Searched for vl, vtype, vsetvl, write_raw:
  remaining hits (2.6 chunk-start state, section 3 vector notes, O12)
  do not depend on the correction and were left.

Correction 2, required header records: VERIFIED.
- STFReader::validateHeader_ asserts isa_, initial_iem_, initial_pc_
  (ext/stf_lib lib/stf_reader.cpp:17-20).
- Places changed: table 1.2 ISA, INST_IEM, FORCE_PC now R; R* legend
  entry removed (no row uses it); new note citing stf_reader.cpp:17-20;
  header-order note now lists ISA, IEM, FORCE_PC among reader
  requirements. The writer order in that note already matched.

Correction 3, TRANSACTION size: VERIFIED.
- pack_impl writes id u64, cycle delta u64, clock_id
  (stf-inc/stf_record_types.hpp:3066-3072); ClockId is uint8_t
  (stf-inc/stf_clock_id.hpp:17); metadata count is uint16_t
  (stf_record_types.hpp:2848, 2855). 1+8+8+1+2 = 20 B, plus metadata
  elements and protocol data.
- Places changed: table 1.2 TRANSACTION row (18+ -> 20+, fields list
  adds metadata count u16); new size note.

Correction 4, spec versus library: VERIFIED (stf_lib side).
- stf_lib reader requires only ISA, IEM, FORCE_PC, TRACE_INFO and
  TRACE_INFO_FEATURE (lib/stf_reader.cpp:17-20,
  lib/stf_reader_base.cpp:12-16); writer header asserts do not require
  COMMENT or PROCESS_ID_EXT (lib/stf_writer.cpp:36-146).
- Spec side not re-read: the spec is not in the repo and no web access
  was used. Taken from misc/uatf_survey.md section 16.
- Places changed: table 1.2 COMMENT, PROCESS_ID_EXT, INST_REG,
  INST_MEM_ACCESS now "O(4)"; note (4) added, referring to
  misc/uatf_survey.md section 16.

## Assumptions made not explicit in the prompt
- "Set UPDATED to the date of the change": the header already read
  2026-11-30, the date of this change, so it was left as is.
- The spec half of correction 4 is accepted from misc/uatf_survey.md
  section 16 (P_UATF-02 read the spec at v1.7, 24e1403).

## Decisions made not explicit in the prompt
- The Corrections section is numbered "10." to follow section 9.
- The R* legend line was deleted, since after correction 2 no row
  uses it.
- Stated in the 2.2 vl / vtype row that vtype is logged only when it
  changes (vector_unit.cc:32); this is part of correction 1's
  precision, not a new finding.
- The 2.1 "CSR side effects" row said "every csr_t::write"; vl/vtype
  go through vector_csr_t::write_raw, so the row was extended.
- SOURCE in the file header still reads P_UATF-01; not changed.

## RVA23 compliance risks and gaps noticed
- Spike-STF still types vl/vtype (and all CSRs) as INTEGER, so a
  reader must know that INTEGER numbers >= 32 are CSR addresses.
- vtype is absent when vsetvl* leaves it unchanged; a reader
  rebuilding vector state must carry it forward.

## Deferred Work
- The vstart finding below, if the DE wants it in the survey (section
  3 vector rows, R column).

## Other Notes
- NEW, not applied: vstart is also logged under R. vstart is a
  vector_csr_t with nonzero mask (condor:riscv/vector_unit.cc:18), so
  vector_csr_t::write -> csr_t::write logs it (csrs.cc:56-61,
  1599-1603). Vector memory ops write it per element
  (v_ext_macros.h:1248, 1286, 1319, 1340) and VECTOR_END writes 0
  (v_ext_macros.h:242-243), including in vsetvl/vsetvli
  (condor:riscv/insns/vsetvl.h, vsetvli.h). log_reg_write is a map,
  so this is one extra INTEGER record (reg 0x008, value 0) per vector
  instruction. Section 3's R column for vector rows (17, 201, 53, 789)
  likely omits these 12 B. Not edited: outside requirements 2-6.
- No correction was rejected.

## Files Modified
- misc/uatf_survey_stf.md
- prompts/P_UATF-01a.md

:: RESULTS:END ::

=============================================================
:: CONTEXT:START ::
# Context Report

Compactions: 0
Run time: 2m.32s active, 2m.32s wall (2026-11-30T19:51:02Z -> 2026-11-30T19:53:34Z, /run P_UATF-01a, ended at the end marker)

## Context Usage

Model: claude-opus-5-5
Tokens: 105.5k / 1m (11%)

### Estimated usage by category

```
Category                  Tokens   Percentage
------------------------  -------  ----------
System prompt             3.3k     0.3%
System tools              20.8k    2.1%
MCP server instructions   749      0.1%
MCP tools (deferred)      5.6k     0.6%
System tools (deferred)   26.9k    2.7%
Memory files              1.6k     0.2%
Skills                    6.4k     0.6%
Messages                  72.7k    7.3%
Free space                861.5k   86.1%
Autocompact buffer        33k      3.3%
```

### Other MCP tools, by server

```
Server                     Tools  Tokens if all were loaded
-------------------------  -----  -------------------------
claude_ai_Claude_Docs      8      2.3k
claude_ai_Gmail            2      541
claude_ai_Google_Calendar  2      564
claude_ai_Google_Drive     2      554
easel                      1      1.6k
```

### Memory files

```
Type     Path                                                     Tokens
-------  -------------------------------------------------------  ------
Project  ua-perf/CLAUDE.md                                        1.6k
AutoMem  ~/.claude/projects/-home-jeff-Development-jeffnye-gh-    58
         uarchlabs-ua-perf/memory/MEMORY.md
```

### Skills

```
Skill             Source          Tokens
----------------  --------------  ------
dataviz           Built-in        ~480
code-review       Built-in        ~410
claude-api        Built-in        ~390
docs              claude.ai sync  ~340
google-workspace  claude.ai sync  ~330
pptx              claude.ai sync  ~330
xlsx              claude.ai sync  ~320
computer-use      claude.ai sync  ~320
docx              claude.ai sync  ~320
built-in-browser  claude.ai sync  ~290
and 25 more                       ~2.9k
```
:: CONTEXT:END ::
