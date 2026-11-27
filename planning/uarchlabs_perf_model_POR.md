# RISC-V Performance Model — Plan of Record

Nov 19, 2026 · @Jeff

We will build our own RISC-V microarchitecture performance model on Sparta, driven by ua-spike, our patch stack on upstream Spike carrying Condor's SimPoint and checkpoint features. STF is replaced by our own trace format, and Mavis by riscv-opcodes plus a slim AspenADL layer of microarchitecture data, with generators that emit the decoders.

## Purpose and requirements

The model exists to choose the best microarchitecture by running many parameter studies, correlated against our RTL. The driving use case is pacino, the co-designed out-of-order RISC-V core in uarchlabs.

- **ISA:** RISC-V RVA23S64, pacino's target; encodings from riscv-opcodes, microarchitecture attributes in an AspenADL layer.
- **Highly parameterized:** every structure size, width, latency and policy is a run-time parameter.
- **Two input modes on one timing model:** trace-driven and execution-driven, from both traces and ELF executables.
- **SimPoint in the flow:** BBV generation, region selection, checkpoints, warmup, weighted results.
- **Scale:** single core or a small multicore.
- **RTL correlation:** the model and RTL emit the same per-instruction events, compared automatically.
- **Studies:** large parameter sweeps run as batch jobs, with reproducible results.

## Decisions

| Area | Decision | Why |
| --- | --- | --- |
| Simulation framework | [Sparta (sparcians/map)](https://github.com/sparcians/map), Apache-2.0 | Most complete open C++ framework for cycle-level CPU models: ports, events, phased scheduler, pipeline and buffer resources, parameters, stats, reports, pipeline viewer, checkpointing. Actively maintained (commits in Nov 2026). |
| Functional model | [ua-spike](https://github.com/uarchlabs/ua-spike): upstream [Spike](https://github.com/riscv-software-src/riscv-isa-sim) plus our patch stack, with features from [Condor's Spike-STF](https://github.com/condorcomputing/condor.riscv-isa-sim) ported without STF | Spike is the RISC-V reference model. Upstream is 442 commits ahead of Condor's fork, with fixes we need, and matches aspenapi's riscv-opcodes pin; Condor's BBV/SimPoint, ROI, warmup and checkpoint features carry over without its STF code. |
| Trace format | Our own, replacing STF | STF is over-engineered and leaves large size and speed gains on the table; our chunked, field-per-stream format is designed for our timing model and correlation needs. |
| Instruction decode | Generated from riscv-opcodes plus an AspenADL microarchitecture layer, replacing Mavis | Encodings match Spike by construction; one source feeds both the model's and pacino's decode. |
| Instruction IDs | One ID per riscv-opcodes entry, kept stable in an append-only ids.yaml; per-instance meaning (call, return, move, zero idiom, read-only CSR) comes from operand-pattern variants and tags | IDs stay one-to-one with riscv-opcodes and Spike names, and operand-dependent meaning doesn't multiply IDs. |
| Latencies | Not in the ISA layer. Each execution unit specifies latency in Sparta parameters through a latency model: fixed, by tag, or a named value-dependent function (early-exit divide, multiply by zero), with per-instruction overrides | Latency belongs to pacino's units, not the ISA; value-dependent cases need operand values that only the units see. |
| Timing model | Written from scratch on Sparta | Olympia carries too much baggage; we copy ideas, not code. |
| Umbrella repo | [uarchlabs/ua-perf](https://github.com/uarchlabs/ua-perf) holds the timing model and pins aspenapi, ua-spike and later Sparta and the trace library as submodules; ua-spike pins only commits on protected patch-stack/* snapshot branches | One commit records exactly which versions a model build used, for reproducible studies; ua-spike's main is force-pushed at each rebase. |

**Rejected:**

- **Olympia:** too much legacy structure to carry forward.
- **Pegasus and Whisper:** compliance unknown; Pegasus development is best-effort.
- **SystemC:** not wanted.
- **gem5, SimEng, ChampSim, Scarab, SST, PyMTL3:** heavier, trace-only, x86-focused, or a poor fit for cycle-level single-core work correlated to RTL.
- **Mavis:** over-engineered for one timing model; riscv-opcodes plus the AspenADL layer and generated tables replace it.
- **STF:** over-engineered, with redundant fixed-width records and single-threaded compression; replaced by our own trace format.

## Architecture

```mermaid
flowchart TB
  W["Workloads<br/>ELF executables, SimPoint regions"] --> F["Functional model<br/>ua-spike: upstream Spike + Condor features<br/>Library-mode stepping API<br/>BBV, ROI, checkpoints, warmup<br/>Wrong-path undo log"]
  F -- writes traces --> T["Trace files<br/>Per-field streams"]
  F -- live stepping --> S["Instruction source<br/>Trace replay or live stepping, one record"]
  T --> S
  A["AspenADL<br/>riscv-opcodes + layer<br/>Uop and fusion rules"] --> DT
  S --> TM
  subgraph TM["Timing model on Sparta"]
    C["Core units<br/>Fetch, predict, decode, rename<br/>Issue, execute, LSU, ROB"]
    M["Memory system<br/>Caches, MSHRs, LLC<br/>Coherence, interconnect"]
    DT["Decoder tables<br/>Generated from AspenADL<br/>Run-time parameters"]
  end
  SW["Sweep driver<br/>Parameters x regions"] --> TM
  TM --> R["Reports<br/>SimPoint-weighted results"]
  R --> SW
  TM --> E["Event records<br/>Per-instruction lifecycle"]
  E --> D["Correlation diff<br/>Per-stage latency, stalls"]
  RTL["RTL monitors (pacino)<br/>Same event schema"] --> D
```

The timing model never knows which mode it is in: one instruction source hands it identical records from trace replay or from live Spike stepping. AspenADL feeds the decoder tables through the generator, and the same event records go to the correlation diff against RTL.

## Functional model work

ua-spike ([uarchlabs/ua-spike](https://github.com/uarchlabs/ua-spike)) is our patch stack on upstream Spike. Condor's Spike-STF fork is the source of its SimPoint and checkpoint features, which are ported onto upstream without STF rather than taken as Condor's tree.

**Repository layout:**

- `vendor/upstream`: an exact copy of riscv-software-src/riscv-isa-sim master, updated by hand at the start of each rebase.
- `vendor/condor-devel`: a frozen copy of Condor's `patch-stack/spike-stf-devel`, the reference and test oracle for the ports.
- `main`: upstream plus our stacks, rebased onto `vendor/upstream` monthly; each rebase is kept as `patch-stack/ua-spike-<date>-upstream-<sha>`.

**Why upstream rather than Condor's tree (checked on 2026-11-25):**

- Condor's devel branch is based on upstream from 2026-05-02, 442 commits behind, and idle since May. Upstream has since fixed the `fli` decoder, AMO/LR/SC fault priority, CBO and hypervisor behaviour.
- Upstream's `encoding.h` comes from riscv-opcodes `c1d9bdf`, aspenapi's pin; Condor's comes from `8bae8f5`.
- Of Condor's roughly 3,300 lines of engine changes, about 1,500 are STF. The parts we keep (BBV, ROI, warmup, checkpoints, about 1,350 lines) read their instruction counters from `StfHandler`, and a trial merge conflicts in 12 files.

**Stack 1: Condor features, ported without STF**

1. A neutral counter object for total, user-mode and ROI user-mode instruction counts.
2. BBV generation, user-mode and PPN filtering, ROI and warmup tracks on that object; BBVs match Condor's build on the same workloads.
3. Checkpoint save and restore, including UART state, SIGUSR1 async checkpoints and checkpoints at an instruction count or NOP macro; restores match Condor's build.
4. Condor's tests and Linux boot scripts, adapted.

New code goes in new files, with thin hooks in `execute.cc`, `processor.cc` and `mmu.cc`, so monthly rebases stay small. Generic pieces such as checkpoints and BBV are offered upstream.

**Stack 2: SimPoint and checkpoint gaps**

- Add the vector register file to checkpoints; no checkpoint code exists in the vector unit today.
- Store ELF symbols (`tohost`/`fromhost`) in the checkpoint so restores are self-contained.
- Optionally save the LR/SC reservation.

**Stack 3: performance-model support**

- **Library-mode API:** our model owns the loop and steps one hart one instruction at a time. Each step returns a record: PC, encoding, registers and values, memory address/size/data, exception or interrupt, CSR side effects.
- **Trace writer:** writes our trace format from that same record, so trace and execution-driven runs see identical data.
- **Wrong-path support:** no decode-only step; real wrong-path execution from the start, because wrong-path effects are where the numbers earn trust. An undo log that records old values of registers, CSRs and memory before each write and rolls back youngest-first on flush. Plus `step_at(pc)` to steer fetch.
- **Store buffer (required):** per-hart pending stores, drained when the model says, with load forwarding. Multicore studies need exact store timing, so stores become visible to other harts only when our store buffer drains them. Wrong-path stores stay in the buffer and are dropped on flush, so they never reach memory.

**Compliance guard:** every push to ua-spike's `main` runs upstream's own regression and every riscv-tests RV64 ISA test, and compares exit codes and commit logs with stock upstream Spike at our base commit. The RISC-V architectural test suite (riscv-arch-test) is not in CI yet; it needs a Sail reference model.

## ISA data: riscv-opcodes plus an AspenADL layer (replacing Mavis)

Mavis is replaced by riscv-opcodes for encodings and a slim AspenADL layer for microarchitecture data. Generators turn the merged data into the timing model's decoder and pacino's decode tables, so both decode the same way by construction.

### Where each kind of ISA data comes from

| Source | What we take | Why |
| --- | --- | --- |
| [riscv-opcodes](https://github.com/riscv/riscv-opcodes), pinned to the Spike fork's commit | Encodings, extension membership; custom instruction encodings in our own extension file | Spike's `encoding.h` is generated from it, so the generated decoder agrees with Spike; small, stable, BSD-3 |
| [UDB](https://github.com/riscv-software-src/riscv-unified-db), pinned, used selectively | RVA23 profile membership, CSR detail | Broader scope, but self-described as under rapid development with data that may be incorrect; everything taken is cross-checked against riscv-opcodes and Spike |
| AspenADL layer (ours) | Functional-unit classes, attribute tags, operand roles and fixed operands, compressed-to-base mapping, vector attributes, uop lists, fusion pairs, operand-pattern variants, pacino decode decisions | Implementation knowledge that no upstream source holds |
| Spike instruction files | Instruction behaviour, including custom instructions | The reference model the compliance checks already run against |

### What we keep from AspenADL

We keep AspenADL's data structures and C++ API, now in [uarchlabs/aspenapi](https://github.com/uarchlabs/aspenapi), as the starting point for the layer's schema and the run-time library. We do not carry forward the `.asp` language and parser, the API's run-time JSON reading and linear-scan decoder, or behaviour descriptions: Spike holds behaviour, and Sail and UDB's IDL cover formal semantics.

The language was a human-efficiency tool. With LLM-written data and code, the value is a validated schema: one source that keeps generated output consistent and checkable, and that feeds both the model and pacino.

### Layer design

- **Format:** YAML or JSON keyed by instruction name, validated against a JSON Schema.
- **Library (Python):** loads the pinned riscv-opcodes, merges the layer into one database (the generators' input), resolves overlapping encodings by specificity (`c.nop` inside `c.addi`, `pause` inside `fence`), validates, and has a reference evaluator that defines the layer's semantics for any instruction word.
- **Generators:** C++ decoder tables for the timing model (decode tree, instruction classes, operand extractors, uop tables) and SystemVerilog decode tables for pacino.
- **CI checks:** encodings against ua-spike's current `encoding.h` and the profile against the ratified RVA23S64 text (both from A3, on every aspenapi push); generated decoders against the reference evaluator, and model tables against pacino tables.
- **Latencies** are not in the layer: units specify them in Sparta parameters through latency models (see Decisions). The layer's tags and variants are what those models and rename key on.
- **Instruction IDs:** one per riscv-opcodes entry, stable across builds through an append-only `ids.yaml`. Per-instance meaning comes from variants, not extra IDs.
- **Operand-pattern variants:** a rule matches the operand fields of one instance: a field equal to a constant or a set (a register, imm = 0, rm = 7, vm, nf, aq/rl, fence pred/succ), equality between fields (rs1 = rs2, rd = rs1), or a CSR-address class. It adds or removes tags or sets attributes such as uop count and serialization class. This covers moves, zero and ones idioms, constants, discarded results (rd = x0), NOPs and hints, call and return, read-only and write-only CSR access, fence and AMO ordering, TLB-flush scope, static versus dynamic rounding mode, vsetvli forms, vector masking, segment counts and reserved encodings. Fusion pairs use the same conditions across two instructions. The full set comes from the operand-pattern catalogue (A9): `isa/catalogue/rva23s64.yaml` lists every pattern of every instruction from a sweep of the operand fields, the riscv-opcodes pseudo-ops and the ISA and assembly manuals' HINT and pseudoinstruction tables, each resolved by `isa/catalogue/patterns.yaml`, and CI holds the layer to it.
- **Custom instructions:** encoding in a riscv-opcodes-format extension file, behaviour in a Spike instruction file, attributes in the layer.
- **Run-time library (C++):** generated tables plus a thin hand-written API that the model calls per instruction: decode, lookup by riscv-opcodes name, operand and type queries, special fields, stable IDs, and per-instruction overrides from Sparta parameters. No file parsing at run time; the build-time tools (importer, validator, generators) are Python.

### Compared with Mavis

|  | Mavis | riscv-opcodes plus AspenADL layer |
| --- | --- | --- |
| Scope and license | RISC-V decoder library, Apache-2.0 | riscv-opcodes BSD-3; layer, library and generators Apache-2.0 |
| Size | About 26,000 lines of templated C++ headers | Python library and generators; generated C++ with no run-time dependencies |
| RISC-V content | 1,755 entries in 136 JSON files | Encodings from riscv-opcodes; layer seeded once from Mavis's 39 type tags |
| Decode | Trie built from JSON stencils at start-up | Decode tree generated at build time |
| Instruction formats | 21 formats written as C++ code | Field definitions from riscv-opcodes, as data |
| RISC-V special cases | Compressed-to-base on 107 entries, overlays on 17, aliases on 5 | Overlaps resolved by specificity; compressed-to-base and fixed operands in the layer |
| Microarchitecture data | Separate uarch JSON merged per instruction | In the layer, also feeding pacino decode |

**Mavis features we do not carry forward:** run-time JSON loading and trie construction; per-instruction factories and form, extractor and context registries; templated custom instruction types; multiple ISA contexts, pseudo-instruction builders and trace-specific extractors.

## Trace format (replacing STF)

We replace STF with our own chunked, field-per-stream trace format. From a code review of [stf_lib](https://github.com/sparcians/stf_lib) (commit of 2026-09-28), we estimate files 3–10× smaller with register and memory data, writing 2–5× faster and reading 5–20× faster. These are estimates from the code, not measurements.

### Why STF leaves room

STF writes each instruction as separate records, each with a 1-byte type tag and fixed-width fields, compressed with zstd level 3 in independent chunks of 100,000 instructions.

| STF record | Bytes | Notes |
| --- | --- | --- |
| Opcode, 32-bit / 16-bit | 5 / 3 | PC is implied |
| Register, per operand | 12 | Register number 2, operand type 1, value always 8 |
| Memory access | 14 | Address 8, size 2, attributes 2, type 1 |
| Memory content | 9 | Always 8 bytes, even for a byte load |
| Branch target | 9 | Full 64-bit target |

A typical load with two sources and one destination is about 64 bytes before compression.

**Size: 3–10× with register and memory data, 2–4× instruction-only.**

- Source register values are redundant: each equals the last value written to that register, so the reader can rebuild them. That is about two-thirds of register bytes.
- The opcode is repeated per dynamic instruction; a per-chunk table of static instructions leaves only branch outcomes and indirect targets in the stream.
- Interleaved fields hide patterns from zstd; field-per-stream layouts with deltas are a known win in trace compression.
- Addresses and values are predictable per PC: stride deltas turn most 8-byte addresses into 0–2 bytes.
- Fixed widths waste bytes: 8-byte memory content always, 4 bytes of size and attributes per access.
- zstd settings are conservative (level 3, reset per chunk, no dictionary); tuning adds perhaps 10–30%, minor next to the above.

**Writing: 2–5× in the library, less end to end.**

- Every field goes through a virtual `fwrite_` with a bounds check and copy: about 15 calls for a 64-byte load.
- Compression runs on one background thread with one chunk in flight, capping output at a few million instructions per second at zstd level 3 (very roughly 300–500 MB/s per core).
- Less raw data means proportionally less compression work.
- End-to-end trace generation is bounded by Spike's own speed; profile a Spike-STF run before counting on the full gain.

**Reading: 5–20× in the library.**

- Each record becomes a pool-allocated object built through a factory, unpacked field by field through virtual reads, and filed in a per-instruction map of vectors.
- Decompression runs on one thread, one chunk ahead, although chunks are independent.
- Field-per-stream data decodes in tight loops into plain arrays, leaving zstd and memory bandwidth as the limits.
- The timing model runs far slower than any reader, so read speed matters most for trace tools and for many sweep jobs sharing storage, where smaller files help more.

### Our format

- **Chunks:** independent, indexed for random access and SimPoint region starts; kept from STF's design.
- **Static instruction table per chunk:** PC to encoding and AspenADL instruction ID.
- **Dynamic streams, one per field:** branch outcomes, indirect targets, memory addresses as per-PC deltas, memory sizes, exceptions and interrupts as events.
- **Optional value stream:** register and memory values, with a register snapshot at each chunk start. The timing model mostly needs addresses and branch outcomes; values serve value-dependent timing and RTL checks. The stream can carry per-instruction source operand values for the unit classes whose latency depends on values (multiply, divide, possibly FP), so trace mode uses the same latency models; without them those units fall back to their fixed latency.
- **Parallel compression and decompression** across chunks.
- **One writer for both modes:** the trace writer and the live execution-driven source share the same record, so trace and live runs see identical data.

## RTL correlation and parameter studies

Correlation against pacino is designed in from the first pipeline, not added later.

**Event schema (shared by model and RTL):**

- One record per instruction: retire sequence number, PC, encoding, and cycle stamps for fetch, decode, rename, dispatch, issue, complete, retire.
- Plus flush and replay events, and per-cycle stall-reason counters per stage.
- Model units mirror RTL block boundaries where possible, so each event has one owner on each side.

**Emitters and comparison:**

- RTL: SystemVerilog bind-in monitors (or DPI) writing the schema to a file.
- Model: a Sparta logger or collector writing the same schema.
- A diff tool matches records on retire order and reports per-stage latency and stall-reason differences, run on micro-benchmarks and on SimPoint regions.

**Parameter studies:**

- A sweep driver generates parameter overrides × SimPoint regions and submits batch jobs.
- Each run has a fixed ID covering parameters, region, model git hash and fork git hash.
- Sparta JSON/CSV reports are collected and combined with SimPoint weights per workload.
- Pipeline collection stays off in sweeps and is turned on only to debug outliers.
- Trace and execution-driven runs of the same region are cross-checked automatically. Trace mode runs the correct path only, trading accuracy for speed for quick screening; microarchitecture decisions rest on execution-driven runs with wrong-path execution.

## Roadmap

```mermaid
flowchart TB
  P1["1 · Foundations<br/>ua-spike on upstream, port BBV and checkpoints, trace format v1<br/>Sparta skeleton: trace source to in-order retire, stats on"] -->|"Gate: arch tests pass on fork and one trace retires"| P2
  P2["2 · First correlation<br/>Event schema agreed with the RTL team<br/>Simple pipe diffed against one micro-benchmark"] -->|"Gate: diff tool reports per-stage deltas"| P3
  P3["3 · Out-of-order core<br/>Add units one at a time, correlating each<br/>AspenADL-generated decoder replaces placeholder decode"] -->|"Gate: core within agreed error of RTL on micro-benchmarks"| P4
  P4["4 · Execution-driven<br/>Library-mode API and live stepping source<br/>Real wrong-path execution with the undo log"] -->|"Gate: trace and exec timing match on the same region"| P5
  P5["5 · Memory and multicore<br/>Caches, MSHRs, LLC, prefetchers, Spike store buffer<br/>Coherence and interconnect for a small multicore"] -->|"Gate: multicore workloads run, memory events correlate"| P6
  P6["6 · Studies at scale<br/>SimPoint automation: checkpoint, warmup, weights<br/>Sweep driver and results store"] -->|"Gate: first full parameter study completes"| DONE["Final model"]
```

Each phase ends at a gate that must pass before the next starts. The AspenADL and generator work runs alongside phases 1 to 3, and trace generation with Condor's BBV support is usable from phase 1.

## Task sequence

Six component workstreams (A–F) run in parallel and converge at six integration milestones, M1–M6, which match roadmap phases 1–6. The final milestone is the finished product: a highly configurable RISC-V out-of-order model running both trace and execution-driven, with every component at its finished version.

Step IDs (A1, B3, …) are used in the **Needs** columns below. A step can start once everything it needs is done.

| Milestone | Steps it needs | What it proves |
| --- | --- | --- |
| M1 Foundations | A1–A3, B1–B3, B5, B6, B9, C1–C3, D1, F1 | An STF-free fork writes our traces from SimPoint regions; an in-order Sparta skeleton retires them |
| M2 First correlation | D2, E1–E3 | The simple pipeline and RTL emit the same events; the diff tool reports per-stage deltas |
| M3 Out-of-order core | A4–A6, A9, D3, D4, E4 | The OoO core, decoded by AspenADL-generated tables, is within agreed error of RTL on micro-benchmarks |
| M4 Execution-driven | B4, B7, B8, D5 | Execution-driven runs with real wrong-path execution; trace and execution runs match on the correct path |
| M5 Memory and multicore | A7, C4, D6, D7, E5, F2 | Memory hierarchy and multicore with model-timed stores; memory events correlate on SimPoint regions |
| M6 Studies at scale | A8, C5, D8, F3–F5 | The first full parameter study completes with SimPoint-weighted results |

### A. AspenADL and generator (owner: Jeff)

| Step | Task | Outcome | Needs | Done |
| --- | --- | --- | --- | --- |
| A1 | Create [uarchlabs/aspenapi](https://github.com/uarchlabs/aspenapi) (Apache-2.0); bring over the Aspen data structures and API as the starting point | Repo with CI; done 2026-11-21, CI green, Boost removed | — | [x] |
| A2 | Layer schema v1: functional-unit classes, attribute tags, operand roles and fixed operands, compressed-to-base, vector attributes, uop lists, fusion pairs, operand-pattern variants (field constants and sets, field equality, CSR-address classes; outputs tags and attributes); no latencies | JSON Schema, ids.yaml and validator; done 2026-11-25, CI green | A1 | [x] |
| A3 | Python library: load pinned riscv-opcodes, merge the layer, resolve overlapping encodings by specificity; confirm the pinned commit covers every RVA23S64 extension | Merged instruction database with tests; done 2026-11-26, CI green: 59 mandatory extensions match the profile text, 746 encodings match ua-spike, 67 overlaps all nested | A2 | [x] |
| A4 | RVA23S64 scalar and privileged layer data: I, M, A, F, D, C, B, Zicsr, Zifencei, Zicond, Zfa, Zfhmin, Zcb, Zimop, Zcmop, Zawrs, Zicbom, Zicboz, hint encodings, H, Svinval; seeded once from Mavis's type tags, variants taken from the A9 catalogue, written with LLM help and validated | RVA23S64 scalar layer complete | A3, A9 | [ ] |
| A5 | Model generator v1 and run-time C++ API, from A3's merged database: decode tree, instruction table, operand extractors, uop tables, ID registry; reserved operand values (c.jr x0, c.lwsp x0, masked vd=v0, rm 5/6, from the A9 catalogue) decode as illegal; CI check that generated decode and evaluation agree with A3's reference evaluator | Generated decoder for the timing model, CI green | A4 | [ ] |
| A6 | pacino generator: SystemVerilog decode tables from the same data; CI check that model and pacino tables agree | Model and pacino decode agree by construction | A5 | [ ] |
| A7 | Vector layer data: V, Zvbb, Zvfhmin, with uop patterns and vector attributes; profile membership from UDB, pinned and cross-checked | Full RVA23S64 coverage | A5 | [ ] |
| A8 | Custom-instruction path: riscv-opcodes-format extension file, Spike instruction file, layer entry | One custom instruction flows to Spike, the model and pacino | A5, B1 | [ ] |
| A9 | Operand-pattern catalogue: sweep every riscv-opcodes entry for operand fields that can be x0, zero or equal to another field; check against riscv-opcodes pseudo-ops and the spec's pseudoinstruction and HINT tables; review against the spec, Spike and pacino's decode RTL (pacino has no rename RTL; idiom elimination is a timing-model parameter, D3) | Reviewed catalogue, encoded as layer variants; done 2026-11-27, CI green (aspenapi 6df2a1b): 2,068 entries, none left for review. Every witness word was run through pacino's RVC expander and decoder (pacino 0913cd0): decode legality agrees except 271 masked vector instructions with vd = v0, reserved by the spec, Spike and the catalogue but decoded by pacino, handed to the pacino RTL work (needed by A6 at the latest) | A3 | [x] |

### B. Functional model (ua-spike)

| Step | Task | Outcome | Needs | Done |
| --- | --- | --- | --- | --- |
| B1 | Create uarchlabs/ua-spike from upstream Spike, with vendor/upstream, vendor/condor-devel and main; CI (B9); add THIRD_PARTY_LICENSES and README_UA.md | Repo builds and CI passes; done 2026-11-26, CI green | — | [x] |
| B2 | Port Condor's instruction counters as a neutral counter object, then BBV generation, user-mode and PPN filtering, ROI and warmup tracks; no STF | BBVs and ROI counts match Condor's build on reference workloads | B1, B9 | [ ] |
| B3 | Port Condor's checkpoints: save and restore, UART state, SIGUSR1 async checkpoints, checkpoints at an instruction count or NOP macro; adapt Condor's tests and Linux boot scripts | Restores match Condor's build; commit logs equal with and without checkpoint and restore | B2 | [ ] |
| B4 | Checkpoint gaps: vector registers, ELF symbols, LR/SC reservation | Checkpoint, restore and compare commit logs, including RVV code | B3 | [ ] |
| B5 | Library-mode API: step one hart one instruction, returning the instruction record | Library plus example driver; its commit log equals `spike --log-commits` | B3 | [ ] |
| B6 | Trace writer on the instruction record | Our traces written for SimPoint regions | B5, C2 | [ ] |
| B7 | Store buffer: per-hart pending stores, drain on model command, load forwarding | Model-timed store visibility; multicore litmus tests pass under RVWMO | B5 | [ ] |
| B8 | Undo log for registers, CSRs and memory; `step_at(pc)`; wrong-path traps, CSR writes, MMIO and host calls held back | Run with wrong-path execution and flushes ends in the same architectural state as without | B5, B7 | [ ] |
| B9 | Compliance CI: upstream's ci-tests regression, plus every riscv-tests RV64 ISA test with exit codes and commit logs compared against stock upstream at our base, on every push | Guard running from B1 onward; done 2026-11-26, 371 tests, CI green | B1 | [x] |
| B10 | Monthly: update vendor/upstream from upstream master, rebase main onto it, kept as patch-stack/ua-spike-<date>-upstream-<sha>; move aspenapi's riscv-opcodes pin to the commit in upstream's encoding.h and run ids --assign; then move ua-perf's submodule pins | Rebased stack with CI green in ua-spike, aspenapi and ua-perf; recurring | B9, A2 | [ ] |

### C. Trace format library

| Step | Task | Outcome | Needs | Done |
| --- | --- | --- | --- | --- |
| C1 | Write the format spec: chunks and index, static instruction table, per-field streams, optional value stream with register snapshots and per-instruction source values, versioning | Spec v1 | — | [ ] |
| C2 | Writer and reader library, single-threaded, with round-trip tests | Library v1 | C1 | [ ] |
| C3 | Benchmark against STF on sample workloads: file size, write speed, read speed | Measured gains; go/no-go on further tuning | C2, B6 | [ ] |
| C4 | Per-PC address deltas, value prediction, parallel compression and decompression | Library v1.1 meeting the size and speed targets | C3 | [ ] |
| C5 | Command-line tools: dump, statistics, region extract | Trace tools | C2 | [ ] |

### D. Timing model on Sparta

| Step | Task | Outcome | Needs | Done |
| --- | --- | --- | --- | --- |
| D1 | Project skeleton in uarchlabs/ua-perf: Sparta tree, parameters, reports, CI; instruction-source interface with a trace backend; placeholder decode | A trace retires through an in-order pipeline with an IPC report | C2 | [ ] |
| D2 | Correlation event logger emitting the shared schema | Model writes event files | D1, E1 | [ ] |
| D3 | Out-of-order core, one unit at a time: fetch and branch prediction, decode and uops, rename, dispatch, issue queues, execute pipes with per-unit latency models, move and zero-idiom elimination as parameters, LSU, ROB and retire, flush | Each unit unit-tested and correlated on its micro-benchmarks | D2, E4 | [ ] |
| D4 | Replace placeholder decode with the AspenADL-generated decoder | No hand-written decode left | A5, D3 | [ ] |
| D5 | Execution-driven instruction source, then wrong-path fetch and flush | Execution-driven runs with wrong-path execution; correct-path results match trace runs | B5, B8, D3 | [ ] |
| D6 | Memory system: L1I, L1D, MSHRs, L2/LLC, prefetchers, TLBs and page walks; store-buffer drain timing | Memory events correlate with RTL | D3, B7 | [ ] |
| D7 | Multicore: N cores, coherence, interconnect | Multicore workloads run; litmus behaviour consistent with the fork | D6 | [ ] |
| D8 | Parameter audit: every structure size, width, latency and policy exposed; preset configurations | Parameter catalogue and presets | D7 | [ ] |

### E. RTL correlation

| Step | Task | Outcome | Needs | Done |
| --- | --- | --- | --- | --- |
| E1 | Agree the per-instruction event schema with the pacino RTL team: retire sequence, PC, encoding, stage cycle stamps, flush and replay events, stall reasons | Schema v1 | — | [ ] |
| E2 | SystemVerilog bind-in monitors in pacino emitting the schema | RTL writes event files | E1 | [ ] |
| E3 | Diff tool: align on retire order, report per-stage latency and stall-reason differences | Diff report on one micro-benchmark | E1 | [ ] |
| E4 | Micro-benchmark suite, at least one per core unit, run in CI on both sides | Suite with CI correlation runs | E2, E3 | [ ] |
| E5 | Correlation on SimPoint regions | Region-level error report | E4, F2 | [ ] |

### F. SimPoint and parameter studies

| Step | Task | Outcome | Needs | Done |
| --- | --- | --- | --- | --- |
| F1 | SimPoint flow on the fork: BBVs, SimPoint, periodic checkpoints, region list with warmup tracks | Region sets for the target workloads | B1 | [ ] |
| F2 | Region runner for both modes: restore checkpoint, warm up, hand over at the interval start | Region runs in trace and execution-driven mode | F1, B4, D5 | [ ] |
| F3 | Sweep driver: parameter × region generation, batch submission, fixed run IDs | Sweep driver | F2, D8 | [ ] |
| F4 | Results store, SimPoint weighting and comparison reports | Study reports | F3 | [ ] |
| F5 | First full parameter study on the target workloads | Final outcome: a configuration chosen from correlated, execution-driven results | F4, E5 | [ ] |

## Licensing

Forking, renaming, modifying and keeping changes private are all allowed; legal review is still required before distribution.

| Component | License | Copyright holder |
| --- | --- | --- |
| Spike core | BSD-3-Clause | Regents of the University of California |
| `stf_tracer.h`, `stf_handler.h` (not carried into ua-spike) | Apache-2.0 | Condor Computing (Jeff Nye, Adam Caughron) |
| `bb_tracer.cc` / `.h` | No header; assumed BSD-3 from repo LICENSE | Condor Computing (to confirm) |
| `json.hpp` | MIT | Niels Lohmann |
| SoftFloat | Berkeley BSD-style | Regents of the University of California |
| Sparta / MAP | Apache-2.0 | Sparcians |
| AspenADL layer, library and generators (new code) | Apache-2.0 | Jeff |
| riscv-opcodes (encodings) | BSD-3-Clause | riscv-opcodes contributors (see its LICENSE) |
| UDB data, if used | Mixed: CC-BY-4.0, MIT and others per file | UDB contributors (check per file before taking data) |

Obligations:

- Keep every existing copyright notice and LICENSE file.
- Mark modified Apache-2.0 files with a change notice and add our copyright line beside theirs.
- Ship the BSD-3, Apache-2.0 and MIT texts with any binary distributed outside the company.
- Keep "Condor" and contributor names out of the product name; credit factually as "derived from Condor Computing's Spike-STF fork of riscv-isa-sim".
- Note the Apache-2.0 patent-termination clause for legal.
- Keep a `THIRD_PARTY_LICENSES` file at the fork's root.

ua-spike carries neither STF nor Mavis, so their Apache-2.0 code and the STF-related Condor files stay out. The one-time import of Mavis's type tags is Apache-2.0 data: credit Mavis in `THIRD_PARTY_LICENSES`.

AspenADL's original code was GPL-3.0. Jeff owns it and has relicensed the parts brought into uarchlabs/aspenapi to Apache-2.0, so no GPL code reaches the model or pacino.

## Risks and open questions

| Risk | Effect | Mitigation |
| --- | --- | --- |
| Patch stack drifts from upstream | Rebases get harder; upstream fixes arrive late | Monthly rebase (B10); thin hooks in execute.cc, processor.cc and mmu.cc with new code in new files; offer checkpoints and BBV upstream |
| Condor's BBV and checkpoint code depends on StfHandler state | Ports take longer or behave differently | Counter object first; Condor's build on vendor/condor-devel as the oracle for BBVs, ROI counts and restores |
| riscv-opcodes pin and ua-spike's encoding.h drift apart | Model and pacino decode differ from Spike | Move the pin in the same step as each rebase (B10); CI check against ua-spike's encoding.h on every aspenapi push (A3) |
| Undo log changes ISA behaviour by mistake | Wrong functional results | Arch tests plus commit-log diff against upstream on every build |
| Spike speed limits fast-forward on long workloads | Long SimPoint runs | Checkpoints at regular intervals; parallel BBV collection |
| Model and RTL block boundaries drift apart | Correlation gets harder | Schema reviewed with the RTL team at each new unit |
| UDB data may be incorrect, by its own README | Wrong profile or CSR data | Use UDB only for profiles and CSR detail; pin a commit; cross-check against riscv-opcodes and Spike |
| riscv-opcodes lacks operand roles and attributes | More layer data to write by hand | LLM-assisted entry checked by the schema; check operand roles against Spike commit logs |
| Trace format gains are estimates from code review | Smaller savings than planned | Prototype on a sample workload in phase 1, compare with STF |

Open questions:

- [ ] Confirm with Condor that `bb_tracer.cc`/`.h` are under BSD-3.
- [x] Review the ISA DSL repo and decide what it generates.
- [x] Multicore memory model: model-timed stores through the store buffer (decided 2026-11-19).
- [ ] Choose user-mode only, or full-system Linux, for multicore workloads.
- [x] Name the renamed fork: ua-spike (decided 2026-11-21).
- [x] AspenADL copyright: held by Jeff, and the code in uarchlabs/aspenapi is relicensed to Apache-2.0.
- [ ] Add riscv-arch-test to ua-spike CI, with Sail as the reference model.
- [ ] Profile a Spike-STF run to measure the trace writer's share of generation time, and confirm the size estimates on a sample workload.
- [x] Trace mode stays correct-path only, trading accuracy for speed as Olympia does today (decided 2026-11-19).

## History

| Version | Date | Comment |
| --- | --- | --- |
| 1 | 2026-11-19 | First plan of record: Sparta, renamed Condor Spike-STF fork, own trace format, riscv-opcodes plus an AspenADL layer, pacino correlation. Includes the task sequence. |
| 2 | 2026-11-21 | Target set to RVA23S64 with scalar and vector ISA data staged separately; ISA run time is generated C++ tables plus a thin C++ API, and aspenapi was created with green CI and Boost removed (A1 done). IDs stay one per riscv-opcodes entry with operand meaning in variants and tags, latencies move from the layer to per-unit latency models, and an operand-pattern catalogue (A9) is added. |
| 3 | 2026-11-25 | A2 done: layer schema v1, 746-entry ID registry and validator in aspenapi, with riscv-opcodes pinned at c1d9bdf. ua-spike created from upstream Spike, with Condor's BBV and checkpoint features to be ported onto it without STF. |
| 4 | 2026-11-26 | B1, B9 and A3 done, and the A9 operand-pattern catalogue built with its pacino RTL review still open: ua-spike CI compares commit logs with stock upstream, and aspenapi builds a merged ISA database checked against the RVA23S64 text, ua-spike's encodings and the catalogue. The model gets an umbrella repo, uarchlabs/ua-perf, pinning aspenapi and ua-spike as submodules, and the nightly upstream sync was dropped. |
| 5 | 2026-11-27 | uarchlabs/ua-perf created with CI green, pinning aspenapi at e6d1ecc and ua-spike at ca279a6 on its first snapshot branch, with CI that checks every pin stays fetchable and runs aspenapi's checks against the pinned ua-spike. A9 done (aspenapi 6df2a1b): the catalogue was reviewed against the spec, Spike and pacino's decode RTL, and the one disagreement, 271 masked vector instructions with vd = v0 that pacino decodes as legal, went to the pacino RTL work. |
