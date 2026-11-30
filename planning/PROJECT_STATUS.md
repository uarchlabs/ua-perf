<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
# Project Status -- RISC-V RVA23 Performance Model Co-Design
```
 FILE:    PROJECT_STATUS.md
 SOURCE:  various
 STATUS:  DRAFT
 UPDATED: 2026-11-22
 CONTACT: Jeff Nye
```

Updated every session. Paste into Claude.ai at session start,
along with the latest perf_session_handoff-NNN.md and CLAUDE.md.

---

## Session-XXX, continued: YY-NNN and YYYY-NNN recorded.

---

## Module Status

| Module | Status      | Tests             | Notes                            |
|--------|-------------|-------------------|----------------------------------|

---

## Technical Debt

Closed rows are in CLOSED_TECH_DEBT.md, with their numbers; a row
moves there in the planning update that closes it.

| #      | Item                               | Resolution path               |
|--------|------------------------------------|-------------------------------|
| TD-01  | uatf v1 is correct path only. A    | Define the wrong-path record  |
|        | wrong-path record kind is reserved | layout, writer and reader     |
|        | in the format but has no defined   | support when UPE wrong-path   |
|        | layout, writer or reader. Traces   | work is scheduled (POR B8,    |
|        | cannot carry wrong-path            | D5). Close when a uatf file   |
|        | instructions.                      | carries both paths and v1     |
|        |                                    | readers still pass.           |

TD-01  uatf correct-path and wrong-path inclusion

  Decision (2026-11-29): uatf v1 carries the correct path only. The format
  reserves a record kind for wrong-path instructions. v1 readers skip it, so
  a later version can add wrong-path content without breaking them. UPT
  stays correct path only (decided 2026-11-19).

  Debt: the reserved wrong-path record kind has no defined layout, and
  neither the ua-spike writer nor the ua-tf reader supports it. A uatf file
  cannot represent wrong-path execution, so wrong-path effects can only be
  studied in UPE, and a trace cannot be used to replay or check UPE
  wrong-path behaviour.

  Resolution path:
  - Define the wrong-path record: how it links to the mispredicted branch,
    where the flush happens, and the instruction content (encoding,
    addresses, values if carried).
  - Writer support in ua-spike, after the undo log and step_at (POR B8).
  - Reader support in ua-tf; v1 readers must still skip the records.
  - Decide whether UPT replays wrong-path records or keeps ignoring them.

  Close when: one uatf file carries both correct-path and wrong-path
  records, a v1 reader still reads its correct path unchanged, and the
  new reader's output matches a UPE run on the same region.


---

## Performance / Verification Debt

Debt that waits for the performance analysis against compiled benchmarks, or
for the formal verification and coverage effort, rather than for a design or
clean-up task. Rows keep their TD numbers and were moved here from Technical
Debt; TD numbers are issued from one sequence across both tables.

Closed rows are in CLOSED_TECH_DEBT.md, with their numbers; a row
moves there in the planning update that closes it.

| #   | Unit     | Item and status                                          |
|-----|----------|----------------------------------------------------------|

---

## Open Items

| Priority | Item                                    | Status              |
|----------|-----------------------------------------|---------------------|

---

## Module specific open items and TBDs

| ID  | Item                                  | Status                 |
|-----|---------------------------------------|------------------------|

---

## Prompt Generation Guide

See PROJECT_CORE.md, Prompt generation rules.
For known failure modes see ANTIPATTERNS.md.

---


### Shared planning documents

TBD

### Shared components track

TBD

