<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
# Project Core -- RISC-V RVA23 Processor Co-Design
```
 FILE:    PROJECT_CORE.md
 SOURCE:  various
 STATUS:  DRAFT
 UPDATED: 2026-11-27
 CONTACT: Jeff Nye
```

Stable reference. Paste into Claude.ai only when methodology
is under discussion. Not required for routine sessions.

---

## Project Overview

ADD project overview

AI-assisted co-design for a parameterized performance model called ua-perf.

ua-perf is the uarchlabs RISC-V performance model for RVA23S64 (first
target: the pacino RTL). It runs in two modes on one model:

- `ua-perf-trace` (UPT): driven from `uatf` trace files, correct path only.
- `ua-perf-exe` (UPE): driven from RISC-V ELFs, shows wrong-path effects.

The domain expert provides architectural decisions
and direction. Claude.ai provides design guidance and writes
experiment prompts. Claude Code implements the RTL and
testbenches.

This project is also a research experiment in AI-assisted
s/w co-design methodology. The prompt framework, results
capture, and experiment discipline are themselves contributions
worth documenting for an audience of experienced performance
architects evaluating AI-assisted design flows.

Repo:  https://github.com/uarchlabs/ua-perf

---

## Terminology

The project record uses two abbreviations that appear in file
names, handoffs and postmortems. They are defined here and
nowhere else.

```
  PA    Planning Assistant. Claude.ai in the web interface.
        Writes prompts, drafts planning documents, evaluates
        results. Handoffs in pa_handoffs/.
  IA    Implementation Assistant. Claude Code in the terminal.
        Writes RTL and testbenches, runs Verilator. Handoffs in
        ia_context/ia_handoffs/.
```

### Task naming convention
Tasks for ua-perf have a leading "P_". 

The catagories for ua-perf have not been defined yet.
```
```

### Process overview
A PA-direct edit -- a planning document the PA drafts and Jeff
pastes without an IA task -- takes NO task number. Cite it as
"PA-direct correction, session-NNN". Attaching an unissued task
ID to one is how INFRA-012 came to be cited three times before it
was ever generated.

---

## Roles

Claude.ai (PA):
- Provides architectural guidance and design recommendations
- Writes experiment session prompts
- Evaluates results reported by Jeff
- Drafts planning document changes for Jeff to apply
- Plans next experiments
- Makes recommendations but defers all decisions to Jeff
- Writes the session handoff, including its own postmortem

Claude Code (IA):
- Reads CLAUDE.md automatically at session start
- Implements model source code per session prompt pasted by Jeff
- Compiles and runs the model and iterates on errors autonomously
- Writes files directly to the repo
- Does NOT modify planning documents; see Planning document
  ownership below
- One experiment = one fresh Claude Code session

Jeff:
- Makes all architectural decisions
- Pastes session prompts from Claude.ai into Claude Code
- Reports Claude Code results back to Claude.ai
- Applies planning document changes drafted by the PA
- Commits results to git
- Bridges Claude.ai and Claude Code

### Workflow

- Claude.ai (web): architectural guidance, writes experiment prompts
- Claude Code (terminal): implements RTL, runs the model
- Jeff: bridges the two

To start a new Claude.ai session:
1. Paste latest pa_handoffs/perf_session_handoff-NNN.md delta
2. Paste planning/PROJECT_STATUS.md
3. Paste CLAUDE.md

The new session has full context and can begin immediately.
Paste planning/PROJECT_CORE.md only when methodology is under
discussion.

---

## Methodology Conventions

### Experiment discipline
- One experiment = one fresh Claude Code session
- Never resume between experiments
- CLAUDE.md is re-read automatically by Claude Code each session
- ASCII only in all RTL comments
- 80 column line width enforced in prompts
- funct6 values must come from riscv-opcodes files, not
  training data
- Read before write: Claude Code reads relevant RTL before
  generating

### Planning document ownership
Planning documents are never modified by the IA. Files under
planning/, pa_handoffs/ and docs/ are read-only in every task.
The IA reports what a document should say; the PA drafts it;
Jeff applies it.

This is not overridable by a task file. A planning path in
Deliverables, or in a "Files expected to change" list, does not
grant write permission -- that list is a convenience and was
never scoped to act as one.

WAIVER. Only an explicit statement from Jeff in the task file,
naming the files and the task ID, permits an IA write. A waiver
covers that task only. It is never precedent and does not
propagate to the next task, even one continuing the same work.
BP-098 through BP-105 ran under such a waiver and it expired
with BP-105.

CLAUDE.md carries the enforcing copy of this rule, in Fixed
Constants. This section is the rationale; that one is the rule
the IA reads.

### Experiment file structure

TBD - see pacino version of this file

## Standing rules

### Postmortem practice
Every PA handoff carries a postmortem of the PA's own
performance in that session, continuing a numbered trend log.
It is not optional and it is not softened. The log exists
because the same failure classes recur -- claims carried into
prompts unchecked, manifests inferred rather than read,
constraints that block real work -- and a named trend is
harder to repeat than an isolated apology.

### Dictate vs. propose
Jeff dictates (micro-architectural intent):
- Predictor hierarchy and component roles
- Prediction pipeline depth and timing availability
- Override and redirect architecture
- Training and update policy

Claude Code proposes (subject to Jeff review):
- Internal signal naming within stated conventions
- SV struct/package decomposition
- Testbench structure
- Parameterization within specified ranges

---

## Repository Layout

TBD

---

## Planning Directory (planning/)

TBD

### Document status

TBD

### Current inventory

TBD

---

# Tools Status

TBD

| Tool       | Version  | Location  | Notes                         |
|------------|----------|-----------|-------------------------------|

### Planning file check

TBD

### Common

TBD

### The regression

TBD
