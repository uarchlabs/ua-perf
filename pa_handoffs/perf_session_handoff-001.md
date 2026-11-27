<!-- SPDX-License-Identifier: Apache-2.0                       -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com -->
# Session Handoff 001

Written by Claude.ai at the end of perf session 000.
Date: 2026-11-26 (session ran 2026-11-19 to 2026-11-26)

This session planned the uarchlabs RISC-V performance model and started
building it. At the end, Jeff chose `uarchlabs/ua-perf` as the umbrella
repo for the model; it is not created yet. It produced the plan of
record, created two repos
(uarchlabs/aspenapi and uarchlabs/ua-spike), and completed A1, A2, A3, B1
and B9. The A9 operand-pattern catalogue is built and delivered but not
pushed yet, and its review against pacino's RTL is still open.

To restore full context, read these in order:

1. `perf_model/uarchlabs_perf_model_POR.md` in the "RISC-V RVA23 Design"
   project: the plan of record, the master copy. It holds the decisions,
   task tables with Done boxes, risks and History.
2. This file.
3. `isa/README.md` in uarchlabs/aspenapi and `README_UA.md` in
   uarchlabs/ua-spike.

---

## What This Session Covered

No earlier session; this was session 000. In order:

- **Framework survey and choice:** Sparta/MAP chosen; SystemC, gem5,
  Olympia, Pegasus/Whisper and others rejected (reasons in the POR).
- **Functional model:** Spike, with Condor's Spike-STF features. First
  planned as a fork of Condor's tree; on 2026-11-25 changed to upstream
  Spike plus a port of Condor's features (see Decisions).
- **STF review:** estimated gains from a new trace format, recorded in the
  POR. STF to be replaced.
- **Mavis review** (including what Olympia actually uses), then
  replacement by riscv-opcodes plus a slim AspenADL layer.
- **AspenADL:** Jeff's DSL. Only the data structures and C++ API were
  kept, in uarchlabs/aspenapi, relicensed by Jeff to Apache-2.0. Boost
  was removed.
- **Layer design (A2):** schema, ID registry, validator.
- **Merged database and reference evaluator (A3).**
- **ua-spike repo and CI (B1, B9).**
- **Operand-pattern catalogue (A9).**

---

## Decisions Made This Session

All of these are also in the POR's Decisions table and History.

### Plan-level decisions

| Area | Decision |
| --- | --- |
| Framework | Sparta (sparcians/map). No SystemC. |
| Timing model | Written from scratch on Sparta; Olympia rejected. |
| Target | RVA23S64 (pacino's target), not RV64GC. |
| Trace format | Our own, replacing STF. Trace mode is correct-path only. |
| Wrong path | Real wrong-path execution with an undo log; no decode-only step. |
| Stores | Store buffer required, with exact store timing. |
| ISA data | riscv-opcodes pinned to Spike's commit, plus the AspenADL layer; Mavis rejected; UDB used only selectively. |
| ISA tooling | Run time is generated C++ tables plus a thin C++ API; build time is Python. |

### Instruction IDs and latencies

- **IDs:** one per riscv-opcodes entry, append-only in `isa/ids.yaml`.
  Operand-dependent meaning (call, return, move, read-only CSR) comes from
  variants and tags, not from extra IDs.
- **Latencies:** kept out of the ISA layer. Units specify them in Sparta
  parameters through latency models: fixed, by tag, or a value-dependent
  function such as early-exit divide.
- **Trace values:** the trace's value stream can carry per-instruction
  source values for units with value-dependent latency.

### Functional model is upstream-based (2026-11-25)

ua-spike = upstream Spike plus our patch stack. Condor's BBV, ROI, warmup
and checkpoint code is ported onto it without STF. Condor's devel branch
is kept frozen as `vendor/condor-devel`, the oracle for the ports.

Why: Condor's tree is 442 commits behind upstream and idle since May
2026, and upstream's `encoding.h` matches aspenapi's riscv-opcodes pin.

### Repository conventions

- **ua-spike branches:**
  - `main` is upstream plus our stacks, rebased about monthly. It is
    force-pushed.
  - `vendor/upstream` is updated by hand at the start of each rebase.
    The nightly sync was dropped.
  - `vendor/*` and `patch-stack/*` are protected by a ruleset; admins
    bypass.
  - Monthly rebase steps are in `README_UA.md`. Step 4 moves aspenapi's
    riscv-opcodes pin.
- **Licenses:** ua-spike additions are BSD-3-Clause, so they can go
  upstream. aspenapi is Apache-2.0.
- **Spike binary name:** still `spike`.

### Umbrella repo: uarchlabs/ua-perf (2026-11-26)

The performance model gets its own repo, `uarchlabs/ua-perf`. It holds
the timing model (workstream D) and pins the other repos as submodules:
aspenapi and ua-spike now, and later Sparta (sparcians/map) and the trace
library. A ua-perf commit therefore records exactly which versions a
model build used, which reproducible studies need.

Name: Jeff first picked `serpico`, then changed to `ua-perf` on
2026-11-27. It follows the `ua-spike` pattern, and as a descriptive name
it needs none of the trademark and right-of-publicity checks that
serpico did.

### How we work

- **Claude does not push.** Claude builds and checks changes in its own
  workspace and delivers a zip. Jeff reviews, commits and pushes, then
  confirms CI.
- **The POR Markdown in the project is the only plan.** Claude edits it
  directly and sends the Markdown file after every change. The Claude doc
  copy (claude.ai/artifact/B3fPaBS9tJckd2UMcU3uPF) is abandoned: stale
  since 2026-11-26, and Jeff has not yet decided whether to delete it.
- **Done boxes:** tick a task only after Jeff confirms CI is green, and
  add a History row (at most two sentences) for each day's work.

---

## Technical Debt Status After This Session

Closed this session:

- **Boost dependency in aspenapi:** removed.
- **riscv-opcodes submodule committed at the wrong commit:** fixed by
  `9a584ba`.
- **Nightly vendor/upstream sync:** dropped as unneeded.

New minor deferred items (not assigned debt numbers):

- **Out-of-bounds bug in aspenapi's C++ code:** in `updateFieldMasks`
  (`src/aspenapi.cpp`, around line 285), `paddedOpcode[j] = opcValue[j]`
  reads out of bounds. The likely fix is `opcValue[j - f.posLsb]`. Found,
  not fixed; awaiting Jeff.
- **Reserved compressed encodings:** the reference decoder does not
  reject riscv-opcodes `_n0`/`_n2` field values, so `c.jr x0` decodes as
  `c.jr`. The catalogue lists these reserved cases, and A5 must reject
  them.
- **Architectural tests in ua-spike CI:** ua-spike CI runs riscv-tests,
  not riscv-arch-test, which needs Sail. Recorded as an open question in
  the POR.
- **riscv-tests subset:** 8 riscv-tests targets are skipped. Ubuntu's
  Linux cross-compiler has no lp64 headers for the v-env, and gcc 13
  can't assemble Zacas, Zabha or Zalasr.
- **Catalogue review item:** one entry is left as `review`: fence with
  fm=8 and sets other than rw,rw.
- **Abandoned Claude doc:** the old POR doc still exists.

Still open (from the POR):

- **A9:** review the catalogue's decisions in `isa/catalogue/patterns.yaml`
  against pacino's decode and rename RTL.
- **Licensing:** confirm with Condor that `bb_tracer.cc`/`.h` are BSD-3.
- **Multicore workloads:** user-mode only, or full-system Linux.
- **Trace writer cost:** profile a Spike-STF run for the trace writer's
  share of generation time, and confirm the size estimates.

---

## Repository State at End of Session

### uarchlabs/aspenapi (public, Apache-2.0)

- **`main` at `43f8440` (A3).** CI green.
  - riscv-opcodes submodule at `ext/riscv-opcodes`, pinned at
    `c1d9bdfbc92a0ac30e8870106df9f55286e6c80a`.
  - Two CI jobs: `build-and-test` (C++) and `isa-layer` (Python).
- **Not pushed yet: `aspenapi_a9.zip`.** It was delivered to Jeff at the
  end of the session. To apply it:
  `unzip -o aspenapi_a9.zip; git add .github/workflows/ci.yml isa python; git commit; git push`.
  After it is pushed:
  - CI adds a "catalogue --check --strict-layer" step.
  - Expect 119 tests passing.
- **Untracked in Jeff's local clone:** `c` and `templates/`. Not ours;
  keep them out of commits.

### uarchlabs/ua-spike (BSD-3-Clause)

- **`main` at `ca279a6`.** CI green.
  - It is upstream `6e18887` plus our 2 commits: CI scripts in `ua/ci/`,
    `ua-ci.yml`, `README_UA.md` and `THIRD_PARTY_LICENSES`.
  - No engine changes yet.
- **Vendor branches:** `vendor/upstream` is at `6e18887`, and
  `vendor/condor-devel` is at `23ac1a9`.
- **Jeff's local clone:**
  - Remotes `upstream` and `condor` have push disabled (`no_push`).
  - `main` tracks `origin/main`.
- **ua-spike CI:**
  - Upstream's ci-tests regression.
  - A commit-log comparison with stock upstream on 371 riscv-tests (pinned
    at riscv-tests `1b3f8bd`).
  - The stock-upstream build is skipped while there are no engine changes.

### Key numbers

| Item | Value |
| --- | --- |
| Instruction set | 746 instructions (base entries plus pseudo-ops emitted into `encoding.h`) |
| Profile | 59 mandatory extensions in 43 riscv-opcodes files, matching the RVA23 profile text (riscv-profiles `e030b70`) |
| Encodings | All 746 match ua-spike's `encoding.h`; `zext_h` is executed by Spike as `packw` |
| Overlaps | 67, all nested; `mop_r_N`, `mop_rr_N` and `c_mop_N` are fully shadowed |
| Layer coverage | Scalar 20 of 331, privileged 1 of 24, vector 5 of 391 (examples only) |
| Catalogue | 2,055 entries: variant 825, rule 199, hint 22, reserved 315, encoding 4, none 689, review 1 |

---

## Files Modified This Session

### uarchlabs/aspenapi

- **Boost removal (`6a083b4`):** `inc/strutil.h` (new), plus
  `aspenapi.h`, `pcode.h`, `apiutils.cpp`, `apirdmdl.cpp`, `main.cpp`,
  `Vars.mk`, `Makefile`, `utils/Makefile`, `inc/system.h`. Deleted
  `inc/cmntypedefs.h`.
- **CI and licenses:** `.github/workflows/ci.yml` and
  `THIRD_PARTY_LICENSES`, created, then extended in A2, A3 and A9.
- **A2 (`0132dbc`):**
  - `isa/schema/layer.schema.json`
  - `isa/profiles/rva23s64.yaml`
  - `isa/layer/rva23s64.yaml`
  - `isa/ids.yaml` (746 IDs)
  - `isa/README.md`
  - `python/aspen_isa/{__init__,__main__,cli,opcodes,layer,ids}.py`
  - `python/tests/{conftest,test_layer,test_ids}.py`
  - `python/requirements.txt`
  - `.gitmodules`
  - `ext/riscv-opcodes`
- **A3 (`43f8440`):**
  - Profile restructured as an `extensions` list.
  - New modules `python/aspen_isa/{decode,merge,evaluate,profile,spike}.py`.
  - `opcodes.py` gained `pseudo_of` and `spike_name` and now uses
    riscv-opcodes' `arg_lut`.
  - CLI commands `merge`, `decode`, `profile`, `spike`.
  - Tests `test_{decode,evaluate,profile,spike,cli}.py`.
  - CI steps for the profile text, ua-spike's `encoding.h` and the
    database artifact.
- **A9 (zip, not pushed):**
  - `isa/catalogue/patterns.yaml`
  - `isa/catalogue/rva23s64.yaml` (generated)
  - `python/aspen_isa/catalogue.py`
  - The CLI `catalogue` command
  - `python/tests/test_catalogue.py`
  - Layer example entries brought in line with the catalogue, with 9 new
    tags
  - A CI step and a README section

### uarchlabs/ua-spike

- **`2c1750e`:**
  - `ua/ci/build-spike.sh`
  - `ua/ci/build-riscv-tests.sh`
  - `ua/ci/commitlog-diff.sh`
  - `.github/workflows/ua-ci.yml`
  - `README_UA.md`
  - `THIRD_PARTY_LICENSES`
  - a sync workflow, removed in the next commit
- **`ca279a6`:** removed the sync workflow, and `README_UA.md` gained the
  monthly rebase steps.

### Project "RISC-V RVA23 Design"

- **`perf_model/uarchlabs_perf_model_POR.md`:** the plan of record. The
  last updates were the A9 status and the ua-perf umbrella repo, both at
  History version 4.
- **`perf_model/perf_session_handoff-001.md`:** this file.

---

## Next Session (002)

0. **Create uarchlabs/ua-perf** with aspenapi and ua-spike as submodules.
   Jeff does steps 1 to 6 below, then Claude checks the result with a
   fresh recursive clone. Claude then drafts the first real content as a
   zip:
   - a README;
   - `THIRD_PARTY_LICENSES`, listing the submodules and their licenses;
   - a `.gitignore`;
   - a CI workflow that checks out recursively, confirms every submodule
     pin can be fetched, and runs aspenapi's ISA checks and tests at the
     pinned commit.

   **Watch out: ua-spike's `main` is force-pushed at every monthly
   rebase.** A pinned commit that is no longer on any branch may stop
   being fetchable. So ua-perf must only pin ua-spike commits that sit on
   a protected `patch-stack/*` snapshot branch. Step 2 creates the first
   one.

   1. **Create the repo on GitHub:** `uarchlabs/ua-perf`, public and
      empty, with no README, license or .gitignore. Jeff chooses the
      license; Apache-2.0 matches aspenapi and Sparta.
   2. **Create a snapshot branch for the ua-spike commit to pin.** In the
      ua-spike clone (admin, so the ruleset allows it):

          git push origin ca279a66d8cba84eeb0207265b0feed8fed2ae1e:refs/heads/patch-stack/ua-spike-2026-11-26-upstream-6e18887

   3. **Clone ua-perf and add the submodules:**

          git clone https://github.com/uarchlabs/ua-perf.git
          cd ua-perf
          git submodule add https://github.com/uarchlabs/aspenapi.git ext/aspenapi
          git submodule add https://github.com/uarchlabs/ua-spike.git ext/ua-spike

   4. **Pin the submodules to known-good commits.** For aspenapi, use the
      A9 commit if it has been pushed and CI is green; otherwise
      `43f8440` (A3). For ua-spike, use the snapshot commit `ca279a6`.

          git -C ext/aspenapi checkout <aspenapi sha>
          git -C ext/ua-spike checkout ca279a66d8cba84eeb0207265b0feed8fed2ae1e
          git submodule update --init --recursive    # riscv-opcodes, berkeley-softfloat-3

   5. **Commit and push:**

          git add .gitmodules ext/aspenapi ext/ua-spike
          git commit -m "Add aspenapi and ua-spike as submodules"
          git push -u origin main

   6. **Verify with a fresh recursive clone:**

          git clone --recursive https://github.com/uarchlabs/ua-perf.git /tmp/ua-perf-check
          git -C /tmp/ua-perf-check submodule status --recursive

      Expect four lines: `ext/aspenapi`, `ext/aspenapi/ext/riscv-opcodes`,
      `ext/ua-spike` and `ext/ua-spike/berkeley-softfloat-3`, all at the
      pinned commits.

   **Rules from then on:**
   - **Moving a pin:** check out the new commit in the submodule, run
     `git add ext/<name>`, and commit. For ua-spike, only pin a commit on
     a `patch-stack/*` branch, so the monthly rebase (B10) ends by
     creating the snapshot and then moving ua-perf's pin.
   - **Bundling repos:** aspenapi and ua-spike already pin riscv-opcodes
     consistently (the A3 CI check). ua-perf pins one aspenapi and one
     ua-spike that belong together.
   - **The POR already reflects this** (updated 2026-11-26): it has a
     Decisions row for the umbrella repo, D1 now happens in ua-perf, and
     B10 now ends by moving ua-perf's pins.

1. **Confirm the A9 push.** Ask Jeff whether `aspenapi_a9.zip` is pushed
   and CI is green. Check with a fresh clone: `main` should no longer be
   at `43f8440`. Then update the A9 row only if needed; it stays
   unticked until the RTL review.
2. **A9 RTL review (Jeff, with Claude's help):** walk through
   `isa/catalogue/patterns.yaml` against pacino's decode and rename. The
   questions:
   - Which idioms does pacino actually eliminate, such as moves and zero
     idioms?
   - Which reserved encodings does it trap?
   - How does it treat fence fm=8?

   A change is a pattern edit followed by `catalogue --write`.
3. **Then one of:**
   - **A4:** RVA23S64 scalar and privileged layer data, with variants
     from the catalogue. The layer check holds new entries to the
     catalogue.
   - **B2:** in ua-spike, build Condor's devel branch as the oracle, then
     add the neutral counter object, then port BBV, ROI and warmup.
     Spike builds take about 10 minutes in Claude's 2-core workspace.
   - **C1:** trace format spec. No dependencies, and it gates D1.
4. **Pending small decisions for Jeff:**
   - Fix the aspenapi out-of-bounds bug?
   - Delete the stale Claude doc?
   - Start E1 (the event schema with the pacino RTL team) early, since
     it gates M2?

Useful commands (aspenapi root, `PYTHONPATH=python`):

    python3 -m aspen_isa validate -q
    python3 -m aspen_isa catalogue --check --strict-layer
    python3 -m aspen_isa catalogue --show addi jalr
    python3 -m aspen_isa decode 00008067 852e
    python3 -m aspen_isa merge -o build/rva23s64.db.json
    python3 -m pytest -q python/tests

---

## Prompt Files Created This Session

None. The work ran in one continuous session. Deliverables went to Jeff
as zips:

| Zip | Contents | Status |
| --- | --- | --- |
| `aspenapi_noboost_changes.zip` | Boost removal | Pushed |
| `aspenapi_a2_layer_schema.zip` | A2 | Pushed |
| `aspenapi_a3.zip` | A3 | Pushed |
| `ua-spike_b1_ci.zip` | B1/B9 | Pushed |
| `README_UA.md` | ua-spike README replacement | Pushed |
| `aspenapi_a9.zip` | A9 | Delivered, not pushed |
