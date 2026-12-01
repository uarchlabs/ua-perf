```
 FILE:    CLAUDE.md
 SOURCE:  various
 STATUS:  WORKING
 UPDATED: 2026-11-30
 CONTACT: Jeff Nye
```

# Project: ua-perf

You are assisting with development of a parameterized performance model
for microprocessors.

The current status of the project is maintained in planning/PROJECT_STATUS.md.

## What this repo is

ua-perf is the uarchlabs RISC-V performance model for RVA23S64 (first
target: the pacino RTL). It runs in two modes on one model:

- `ua-perf-trace` (UPT): driven from STF trace files, correct path only.
- `ua-perf-exe` (UPE): driven from RISC-V ELFs, shows wrong-path effects.

## Terms

- Use "performance model", not "timing model"
- Use "aspenapi"/"AspenAPI", not "AspenADL".

## Git submodules

- `ext/aspenapi` -- this is a library that provides machine readable access
  to the RISC-V instruction set architecture. It is backed by an official
  RISC-V organization package that specifies the ISA. aspenapi pins
  a version of riscv-opcodes.

- `ext/ua-spike` -- functional or execution model. Spike is an official
  golden reference for the execution behavior of RISC-V instructions. 
  ua-spike is a modified fork of the official Spike. The modifications
  add trace and bbv generation features to Spike. ua-spike output is
  consumed by ua-perf.

- `ext/stf_lib` -- trace format. sparcians stf_lib reads and writes STF
  (Simulation Trace Format) instruction traces. ua-spike generates these
  files, ua-perf consumes these files.

- `ext/map` -- Modeling Architectural Platform is a simulation 'framework'
  used when building cycle accurate/approximate performance models. Within
  MAP ua-perf uses Sparta which provides clocking and other features.

Not all of these submodules are currently present.

## uarchlabs Co-design methodology

There are three components to the methodology, a domain expert (DE), a planning
assistant (PA), and an implementation assistant (IA).

- DE is human, also called "the architect" or AR.
- PA is Claude.AI, aka c.ai
- IA is Claude Code, aka c.code

The DE is the final arbiter of all decisions. The DE and PA work together
to define the project goals and next steps.

The DE and PA develop plans, goals and create markdown "task files" for the IA.
As part of the planning the DE+PA create "planning files". These are
specifications and recordings of design decisions. In addition the PA manages
progress, open and closed technical debt in markdown.

A script extracts a prompt from the task file. The IA follows the 
instructions found in the prompt and writes results back to the task file.
A claude command also has the IA report run statistics, time, context
used, number of compactions to the task file.

DE+PA provide their assessments of the results and the DE commits this as
part of the task record.

When the PA context approaches a maximum a "session handoff" is performed.
The PA writes progress from the current session and expected next steps
for the next session in a markdown file perf_session_handoff-NNN.md. If the
current session is 001, the current handoff file is -001.md. Handoffs
are numbered for the session they are to be used.

## Planning files are specifications

You are not permitted to write to any planning file without express
permission. Most planning files are kept under ./planning, this file
is kept at the root directory, but it is also considered a planning file.

## Other aspects

- Output should be ASCII only. This includes code comments.
- An 80-column line width is maintained for all documents.
- Read relevant existing source before writing new code.

## Project context

- Other project context:
    - planning/ANTIPATTERNS.md - Known failure modes when writing prompts 
      for the IA.  Load this file only when writing or reviewing prompts.

		- planning/PROJECT_CORE.md - project process reference. provided to IA or
		  PA only when methodology is under discussion. Not required for routine
      sessions.
    - planning/PROJECT_STATUS.md progress and status tracking
    - planning/CLOSED_TECH_DEBT.md - history of technical debt, now closed
    - planning/PA_PROJECT_INSTRUCTIONS.md - the expected communication style 
- planning/ua_perf_roadmap.md - the development plan: milestones, tasks,
  status and decisions.
- planning/uarchlabs_perf_model_POR_deprecated.md - the former plan of
  record. Deprecated, reference only, not updated.
- ./templates - blank file template forms
    - These are also considered planning files.
- ./pa_handoffs - recording of the pa session to session handoffs
    - These are also considered planning files.
