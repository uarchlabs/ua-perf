<!-- SPDX-License-Identifier: Apache-2.0                       -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                -->
# ua-perf

ua-perf is the uarchlabs RISC-V performance model: a cycle-level,
highly parameterized out-of-order core model for RVA23S64, built on
[Sparta](https://github.com/sparcians/map) and correlated against the
pacino RTL. It runs from traces or execution-driven from ELF executables,
with SimPoint regions, and is meant for large parameter studies.

This repo holds the timing model and pins every component it is built
from as a git submodule, so one ua-perf commit records exactly which
versions a model build used.

Status: the submodules are in place. The timing model (task D1, a Sparta
skeleton that retires a trace through an in-order pipeline) has not
started yet.

## Components

| Path | Repo | What it is | License |
| --- | --- | --- | --- |
| `ext/aspenapi` | [uarchlabs/aspenapi](https://github.com/uarchlabs/aspenapi) | ISA data: riscv-opcodes plus the AspenADL layer, the operand-pattern catalogue, and the generators for the model's decoder tables | Apache-2.0 |
| `ext/ua-spike` | [uarchlabs/ua-spike](https://github.com/uarchlabs/ua-spike) | Functional model: upstream Spike plus our patch stack | BSD-3-Clause |

Planned: Sparta (sparcians/map) and the trace library.

aspenapi pins its own riscv-opcodes, and ua-spike pins Berkeley SoftFloat;
both come along with a recursive clone.

## Getting the code

```sh
git clone --recursive https://github.com/uarchlabs/ua-perf.git
# or, in an existing clone:
git submodule update --init --recursive
```

`git submodule status --recursive` should list four submodules, none
with a `-` or `+` prefix: `ext/aspenapi`, `ext/aspenapi/ext/riscv-opcodes`,
`ext/ua-spike` and `ext/ua-spike/berkeley-softfloat-3`.

## Moving a pin

Pins only move forward, and only to commits whose own CI is green.

```sh
git -C ext/<name> fetch
git -C ext/<name> checkout <sha>
git submodule update --init --recursive
ci/check-pins.sh
git add ext/<name>
git commit -m "Move <name> pin to <short sha>"
```

Rules:

- **ua-spike:** pin only commits on a protected
  `patch-stack/ua-spike-<date>-upstream-<sha>` snapshot branch. ua-spike's
  `main` is force-pushed at each monthly rebase, so a commit that is only on
  `main` can stop being fetchable. The monthly rebase (roadmap P_SPIKE-R1)
  ends by creating the snapshot and then moving this pin.
- **aspenapi:** pin commits on aspenapi's `main`.
- **Together:** pin an aspenapi and a ua-spike that agree. aspenapi's
  riscv-opcodes pin must be the commit that ua-spike's `riscv/encoding.h`
  was generated from; CI checks this against the pinned ua-spike.

## CI

`.github/workflows/ci.yml` runs on every push and pull request to `main`:

- **pins:** a recursive checkout, then `ci/check-pins.sh`. It checks every
  submodule is at its pinned commit, aspenapi's pin is on its `main`, and
  ua-spike's pin is on a `patch-stack/*` branch.
- **aspenapi-isa:** aspenapi's ISA checks and tests at the pinned commit:
  layer and ID validation, the profile against the RVA23S64 text, encodings
  against the **pinned** ua-spike's `encoding.h`, the operand-pattern
  catalogue, the merged database (kept as a build artifact) and the Python
  tests.
- **aspenapi-cpp:** builds aspenapi's C++ library and runs its tests.

Spike itself is built and tested in ua-spike's own CI, not here.

## License

ua-perf's own files are Apache-2.0 (see [LICENSE](LICENSE)). Each submodule
keeps its own license; see [THIRD_PARTY_LICENSES](THIRD_PARTY_LICENSES).
