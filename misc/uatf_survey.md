<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
# uatf Survey, Part 2: Other Formats and Determination
```
 FILE:    uatf_survey.md
 SOURCE:  P_UATF-02
 STATUS:  DRAFT
 UPDATED: 2026-11-30
 CONTACT: Jeff Nye
```

## 1. Summary and determination

Scope. Eleven trace formats and three generic containers were surveyed
from published documents and source code and compared with STF as
analyzed in misc/uatf_survey_stf.md (P_UATF-01). Nothing was run,
timed, sized or downloaded. Tags: [P] published by the source, [D]
derived from a published layout, [E] estimated. All gains are against
zstd-3 .zstf from a correct STF writer holding the same content.

Compression: LIKELY.
- Instructions only: 2-6x smaller [E]. Mode M (addresses + data): 1.3-
  2.5x [E]. Mode M+R (registers too): 1.2-2x [E].
- Ranked techniques: (1) address modeling plus per-field streams
  (O3b+O2); (2) code table and control-flow modeling (O3a + new N1,
  N2); (3) value modeling (O5 + new N3); (4) codec tuning (O6);
  (5) record structure from the opcode (O1, which includes O4).
- Evidence: N-Trace's reference encoder reaches 0.22 bits/inst on the
  RISC-V trace test set and 1.7 bits/inst on a Linux window [P, D].
  SIFT is 1 B per sequential instruction before zlib [P]. drmemtrace
  and SIFT store each encoding once per PC or page, not per dynamic
  instruction [P]. STF stores a 5/3 B opcode for every dynamic
  instruction and a 9 B target for every taken branch [P].
- Risk: ChampSim reports under 1 B/inst with xz for 64 B records that
  carry addresses [P]. So a strong codec already removes much address
  redundancy, and data values may dominate compressed size. The gain
  at equal content is therefore set by the value streams, which no
  surveyed format compresses well. See section 17.2.

File I/O: read LIKELY, write POSSIBLE.
- Read, library level: 3-10x faster [E], from a lean decoder (O9),
  decode once per static instruction (new N7) and fixed-size batched
  buffers (new N9). drmemtrace and SIFT read without allocating per
  record; STF allocates or recycles one object per record [P].
- Write: 2-5x less library CPU [E] (O10, O7, new N6), but only 1.0-2x
  end to end [E]. Condor Spike-STF, like upstream --log-commits, forces
  Spike's slow path and turns off TLB caching while tracing
  (condor:riscv/execute.cc:291-296, condor:riscv/mmu.cc:466-469) [P].
  That cost is the tracer's, not the format's.
- Modeling (O3, O5) adds per-access work on both sides, so its size
  gain partly trades against the speed gains.

Reconciliation with P_UATF-01 (detail in section 17.4):
- Confirmed: O1, O2, O4 (as part of O1), O6, O7, O8, O9, O10, O11,
  O12.
- Revised: O3, split into O3a (code and control flow; raised to 2-6x
  on the instruction stream) and O3b (addresses; lowered to 1.2-2x on
  the address stream). O5 lowered to 1.1-1.5x overall.
- Rejected: none.
- New: N1-N10.

Other findings:
- No surveyed format carries a vector element index or segment field
  number, or the fault-only-first element, as an explicit item. The
  mask value appears only as a full v0 source register record in STF
  (RVA23 gaps, section 4).
- The published STF spec (v1.7) and stf_lib differ in the EVENT
  width, one enum and the required-record rules. The spec leaves the
  .zstf container undefined (section 16).

## 2. Comparison tables

Format keys, used in sections 2-4:
- STF: STF format (stf_lib da90b0d).
- SSTF: Spike-STF output (Condor, 23ac1a9).
- CS: ChampSim input_instr.
- CVP: CVP-1.
- G5E: gem5 elastic trace.
- G5I: gem5 InstPBTrace.
- RT: Renode ReTrace v5.
- TBM: TBM FlatBuffers.
- DR: drmemtrace final format.
- SIFT: Sniper SIFT.
- ET: E-Trace v2.1.
- NT: N-Trace 1.0.
- SL: Spike --log-commits.
- PQ: Parquet.
- AR: Arrow IPC.
- PB: protobuf.

Cell codes:
- Y: carried.
- N: not carried.
- i: implied, not stored.
- d: derived by decoding the stored encoding.
- p: partial (see the format section).
- o: optional mode.
- s: schema-defined (generic container).
- n.d.: not documented.

### 2.1 Content

```
Fmt   PC  Enc        Reg#  RegVal    MemAddr  MSize MData   Exc   CSR
----- --- ---------- ----- --------- -------- ----- ------- ----- ----
STF   i   every inst Y     src+dst   Y        Y     Y       Y     Y
SSTF  i   every inst dst   dst (v=0) Y        Y     Y       Y     p
CS    Y   N          Y     N         Y <=6    N     N       N     N
CVP   Y   N (class)  Y     dst       Y (1)    Y     p (ld)  N     N
G5E   Y   N          N     N         PA(+VA)  Y     N       N     N
G5I   Y   Y          N     N         Y        Y     N       N     N
RT    Y   o          o     o (sel.)  VA+PA    N     Y 8 B   N     p
TBM   Y   Y          d     N         VA list  N     N       N     N
DR    Y   once/PC/ch d     N         VA       Y     N       p     N
SIFT  i   once/page  d     N         VA <=2   d     N       N     N
ET    i   N (image)  N     N         p (o)    p     p (o)   Y     p
NT    i   N (image)  N     N         N        N     N       p     N
SL    Y   every inst dst   dst       VA       p     st only i     Y*
PQ/AR s   s          s     s         s        s     s       s     s
PB    s   s          s     s         s        s     s       s     s
```

Notes:
- SL Exc is i: a trap appears only as a PC and privilege change.
- SL CSR is Y*: trap CSR writes are dropped (section 13).
- SSTF CSR is p: CSRs are typed INTEGER (misc/uatf_survey_stf.md 4.3).
- ET memory is the optional data trace.

### 2.2 RVA23 content

```
Fmt   Vec elem addr    Mask      FOF      vl/vtype      VA/PA    Priv  Trap
----- ---------------- --------- -------- ------------- -------- ----- ----
STF   per access, no   v0 src    vl reg   CSR reg       VA; PA   no V  Y
      index                                             via PTW
SSTF  per elem, no idx N         N        R only, as    VA       N     Y
                                          INTEGER (1)
CS    <=6 total        N         N        N             one      N     N
CVP   N (one EA)       N         N        N             one      N     N
G5E   N (one/record)   N         N        N             PA+VA    N     N
G5I   p (repeated)     N         N        N             n.d.     N     N
RT    n.d.             o (regs)  N        at vset*      VA+PA    N     N
TBM   VA list          N         N        lmul/sew/vl   VA       N     N
DR    per elem         skipped   N        N             VA+PA o  N     p
                       addrs
SIFT  <=32 spans       N         N        N             VA+maps  N     N
ET    p (MMA ext)      N         N        N             n.d.     Y     Y
NT    N                N         N        N             VA       Y+V   p
SL    per elem, order  N         vl write e/m/l prefix  VA       no V  i
```

(1) Correction to misc/uatf_survey_stf.md 2.2: see section 15.

### 2.3 Size and compression

```
Fmt   Record       B/inst uncomp.       Compressed       Codec, level  Unit
----- ------------ -------------------- ---------------- ------------- -----
STF   tagged,      5.0 base, 13.1 M,    0.3-1 base,      zstd 3        100k
      packed       21.8 M+R [D]         3-6 M [E]                      inst
CS    fixed 64 B   64 [D]               <1 B/inst [P]    xz/gz/bz2     file
CVP   variable     13-39 [D]            n.d.             gzip, n.d.    file
G5E   protobuf     ~20-40/record [D]    n.d.             gzip 6        file
G5I   protobuf     ~24 + 12-14/acc [D]  n.d.             gzip 6        file
RT    tagged       14, +26/access [D]   n.d.             gzip Fastest  file
TBM   FlatBuffers  ~140 [E]             n.d.             none          frame
DR    fixed 12 B   12 + 12/access [D];  n.d.             zip-6, zstd-3 10M
                   raw ~4 [D]                            or lz4        inst
SIFT  bit-packed   1 seq, +8/addr [D]   n.d.             zlib 9        file
ET    bit packets  n.d.                 n.d.             none          sync
NT    6-bit bytes  0.22 b/i kernels,    (no codec)       none          sync
                   1.7-4.9 b/i OS [P]
SL    text         44-90 [D]            n.d.             none          none
PQ    columnar     s                    n.d.             per page      page
AR    columnar     s                    n.d.             lz4/zstd      batch
PB    TLV varint   8-15 example [D]     n.d.             none          msg
```

"b/i" is bits per instruction. N-Trace figures exclude encodings,
registers and memory (section 12).

### 2.4 Random access, read path and other criteria

```
Fmt   Seek            Read path            WrPath Harts         License
----- --------------- -------------------- ------ ------------- ---------
STF   chunk index     object per record    N      PROCESS_ID    Apache-2
CS    none            bulk memcpy          N      file per CPU  Apache-2
CVP   none            read per field, new  N      single        Unlicense
G5E   none            parse msg, heap node squash file per CPU  BSD-3
                                           loads
G5I   none            parse msg            N      cpuid field   BSD-3
RT    none            Python, per field    N      file per CPU  MIT
TBM   frames (unused) Python dataclass     N      file per hart Apache-2
DR    zip chunk       fixed buf, hash/inst N (1)  file per thr  BSD
SIFT  file split      inflate per field    N      file per thr  MIT (2)
ET    sync packets    bit-level + image    N      per hart, ID  CC-BY-4
NT    sync messages   byte-level + image   N      SRC field     CC-BY-4
SL    none            text parse           N      core id       BSD-3
PQ    page index      column reassembly    s      s             Apache-2
AR    batch footer    zero-copy columns    s      s             Apache-2
PB    none            per-field tag decode s      s             BSD-3
```

(1) Scheduler speculation API feeds nops only (section 9.7).
(2) Repository also has a non-commercial LICENSE.academic; which one
covers sift/ is not stated (section 10.11).

Versioning and extensibility:
- STF: version 1.6, feature bits, no record length.
- CS, CVP, SL: no header and no version.
- G5E, G5I, TBM, PB: schema evolution (protobuf field numbers or
  FlatBuffers tables).
- RT: version byte, which must equal 5; no record length.
- DR: two version numbers, file-type bits, marker space above 100.
- SIFT: option bits; unknown "Other" records skipped by size.
- ET, NT: protocol version and reserved formats or TCODEs.
- PQ, AR: in-file schema and metadata version.

## 3. Measurements to confirm

### 3.1 UATF-03 (STF baseline)

Use one fixed workload set for all of these.

- B1. Bytes per instruction for each Spike-STF mode (base, M, R, M+R):
  uncompressed .stf and .zstf at zstd-3. Gives the baseline for every
  ratio in section 1 and checks the [E] ranges in
  misc/uatf_survey_stf.md 2.3.
- B2. Compressed bytes by stream. Split one .stf into per-record-type
  files (opcode, PC target, memory access, memory content, register,
  event) and compress each at zstd-3. Report each stream's share of
  total compressed bytes. This ranks O3a, O3b and O5 and decides the
  determination's main risk.
- B3. Codec sweep on the whole stream and on the B2 streams: zstd
  levels 1, 3, 9, 19; zstd long mode; xz -6; chunk sizes 10k, 100k and
  1M. Report bytes per instruction and compression ns/inst (O6), and
  the ChampSim-style xz result.
- B4. Instruction-stream statistics:
  - instruction mix;
  - taken-branch rate;
  - share of 16-bit instructions;
  - distinct PCs per 100k-instruction chunk (sizes the code table of
    N1);
  - indirect-jump rate and returns as a share of indirect jumps (N2).
- B5. Address predictability. For each memory access, check whether
  address = (last address at the same PC) + (last stride at that PC).
  Report the hit rate and the entropy of the residual, in bits per
  access.
- B6. Value predictability:
  - last-value hit rate per PC, for load data and destination values;
  - share of values with zero or sign-repeat upper bytes.
- B7. Spike run time in four cases: no tracing; tracing hooks on with
  the STF writer stubbed (slow path only); full .zstf writing; full
  .stf writing. Report writer share and slow-path share of
  generation time.
- B8. STF read cost in ns/inst for:
  - STFInstReader;
  - raw STFReader;
  - decompression alone;
  - consumer wait in decompress_result_.get();
  - producer wait in compression_done_.get().
- B9. Index rewrite time against trace length (O11), and seek latency
  against target instruction number (O12).

### 3.2 UATF-06 (uatf benchmark)

Run on the same workloads, with a content-equality check against the
STF trace (same instructions, addresses, sizes, values and events).

- U1. Bytes per instruction per mode and per stream, against B1 and
  B2.
  - Compression verdict confirmed if mode M is at least 1.3x smaller
    than B1 at zstd-3 with write cost no worse.
  - Refuted if mode M is less than 1.1x smaller.
- U2. Library write cost in ns/inst, and end-to-end Spike time,
  against B7.
- U3. Read cost in ns/inst to a per-instruction struct, with 1, 2 and 4
  decompression threads, against B8.
  - Read verdict confirmed at 3x or better.
  - Refuted below 1.5x.
- U4. Cost of each modeling technique: bytes saved per added ns/inst
  on read and on write, per stream.
- U5. Seek latency and snapshot bytes per chunk, against B9.

## 4. Content inventory

This section is input to UATF-02 requirements, not a requirements
list. The format keys are those of section 2. An "x" means the format
carries the item, as stored or as an optional record. The STF column
is the format, and "s" marks items Spike-STF writes.

```
Item                          STF CS CVP G5E G5I RT TBM DR SIFT ET NT SL
----------------------------- --- -- --- --- --- -- --- -- ---- -- -- --
PC, absolute or implied       x s x  x   x   x   x  x   x  x    x  x  x
Instruction length            x s .  .   .   x   x  .   x  x    .  x  x
Encoding, per dynamic inst    x s .  .   .   x   x  x   .  .    .  .  x
Encoding, once per PC/page    .   .  .   .   .   .  .   x  x    .  .  .
Mnemonic / operand strings    .   .  .   .   .   .  x   .  .    .  .  .
Instruction class or flags    .   x  x   x   x   .  x   x  x    .  .  .
Branch taken flag/bit         i   x  x   .   .   .  .   x  x    x  x  .
Branch target, all taken      x s i  x   .   .   .  x   .  i    .  .  .
Indirect target only          .   .  .   .   .   .  .   x  .    x  x  .
Return inferred (RAS)         .   .  .   .   .   .  .   .  .    x  x  .
Dest register numbers         x s x  x   .   .   x  x   d  d    .  .  x
Source register numbers       x   x  x   .   .   x  x   d  d    .  .  .
Dest register values          x s .  x   .   .   x  .   .  .    .  .  x
Source register values        x   .  .   .   .   x  .   .  .    p  .  .
Register dependencies (seq)   .   .  .   x   .   .  .   .  .    .  .  .
Initial register state dump   x s .  .   .   .   .  .   .  .    .  .  .
Memory virtual address        x s x  x   o   x   x  x   x  x    x  .  x
Memory physical address       p   .  .   x   .   x  .   o  p    .  .  .
Memory access size            x s .  x   x   x   .  .   x  d    x  .  p
Memory access type R/W        x s x  x   x   x   x  x   x  d    x  .  x
Load data value               x s .  p   .   .   x  .   .  .    x  .  .
Store data value              x s .  .   .   .   x  .   .  .    x  .  x
Atomic operands/values        p   .  .   .   .   x  .   .  .    x  .  p
Masked-off element address    .   .  .   .   .   .  .   x  .    .  .  .
Coalesced vector spans        .   .  .   .   .   .  .   .  x    .  .  .
Vector register value (VLEN)  x   .  p   .   .   p  .   .  .    .  .  x
vl/vtype at vset*             x p .  .   .   .   x  .   .  .    .  .  x
lmul/sew/vl per vector inst   .   .  .   .   .   .  x   .  .    .  .  x
VLEN declaration              x   .  .   .   .   .  .   .  .    .  .  .
Mask value per instruction    p   .  .   .   .   .  .   .  .    .  .  .
Element index / segment field .   .  .   .   .   .  .   .  .    .  .  .
Fault-only-first element      .   .  .   .   .   .  .   .  .    .  .  p
CSR write (address, value)    x p .  .   .   .   p  .   .  .    x  .  x
Exception/interrupt cause     x s .  .   .   .   .  .   p  .    x  p  .
Trap value (tval)             .   .  .   .   .   .  .   .  .    x  .  .
Trap handler address          x s .  .   .   .   .  .   p  .    x  x  .
Interrupted / faulting inst   p   .  .   .   .   .  .   x  .    x  .  .
Privilege mode                p   .  .   .   .   .  .   .  .    x  x  x
Virtualization (V) bit        .   .  .   .   .   .  .   .  .    .  x  .
Context / process / ASID      x   x  .   .   .   .  .   x  .    x  x  .
Hart / core / thread ID       x   .  .   .   x   .  .   x  x    x  x  x
Timestamp or tick             .   .  .   x   x   .  .   x  .    x  x  .
Syscall number / arguments    .   .  .   .   .   .  .   x  x    .  .  .
Page table walk / PTEs        x   .  .   .   .   .  .   .  .    .  .  .
VA-to-PA page mapping         .   .  .   .   .   .  .   x  x    .  .  .
Thread create/join/sync       .   .  .   .   .   .  .   x  x    .  .  .
Function args / return vals   .   .  .   .   .   .  .   x  x    .  .  .
Wrong-path / squashed inst    .   .  .   p   .   .  .   .  .    .  .  .
Micro-op                      x   .  .   .   .   .  .   .  .    .  .  .
Bus master access             x   .  .   .   .   .  .   .  .    .  .  .
Free-text comment / tool SHA  x s .  .   .   .   x  .   .  .    .  .  .
Extension string (ISA)        x   .  .   .   .   x  .   x  x    p  p  .
Chunk/sync state re-emit      .   .  .   .   .   .  .   x  .    x  x  .
User-defined markers          .   .  .   .   .   .  .   x  x    .  x  .
```

Notes on the inventory:
- "p" in the STF column: PA only through page-walk records; privilege
  through MODE_CHANGE events with no V bit; atomics as ordinary memory
  records; a faulting instruction is an opcode plus EVENT.
- "s p": Spike-STF writes vl/vtype and CSRs only with R, typed INTEGER.
- CS "Branch target i": the reader takes the next record's PC. SIFT
  does the same.
- RT source values: TrackRegisters can log selected registers before
  execution (section 7).
- DR "Encoding, per dynamic inst" is "." because the final format
  stores it once per PC per chunk.
- STF "Mask value" is p: only as a full v0 source register record.
  SL "Fault-only-first" is p: the vl write is logged, not the
  faulting element.

## 5. ChampSim

Surveyed:
- ChampSim master 5f0be14a12f81baec35583dd4721afa654e93981
  (2026-11-13). Two on-disk record types: input_instr (default) and
  cloudsuite_instr (-c).
- Tag 2022-01 at 32a14451d4c706f9ef60263ef3f151c5ab70286c, for the old
  popen-based reader.

Paths below are at master unless marked CS22.

### 5.1 Criteria

Content:
- input_instr (`inc/trace_instruction.h:36-49`): ip u64, is_branch u8,
  branch_taken u8, destination_registers[2] u8, source_registers[4]
  u8, destination_memory[2] u64, source_memory[4] u64.
- cloudsuite_instr (`:51-66`) has 4 destination registers, 4
  destination memory slots and asid[2].
- Not carried: encoding, register values, memory size and data,
  exceptions, CSRs. "ChampSim traces contain no opcode-specific
  information" (`docs/src/index.rst:80`).
- The branch target is not stored. The reader takes it from the next
  record's ip (`src/tracereader.cc:29-33`).
- The branch type is inferred from use of the reserved registers SP 6,
  FLAGS 25 and IP 26 (`inc/trace_instruction.h:25-27`,
  `inc/instruction.h:144-191`).

RVA23 content:
- At most 4 load and 2 store addresses per record, so vector elements
  beyond that cannot be carried [E].
- No mask, vl/vtype, privilege or trap fields.
- The PIN tracer writes virtual EAs (`tracer/pin/champsim_tracer.cpp:
  241-246`).

Size:
- input_instr is 64 B [D]: 8 + 2 + 2 + 4 + 48. cloudsuite_instr is
  96 B with padding [D].
- "approximately 64 bytes per instruction, but they generally compress
  down to less than a byte per instruction using xz compression" [P]
  (`tracer/pin/README.md:58`).
- DPC-3 file sizes are published (for example
  600.perlbench_s-210B.champsimtrace.xz, 155,413,040 B [P],
  https://dpc3.compas.cs.stonybrook.edu/champsim-traces/speccpu/,
  files dated 2022-09-12). Instruction counts are not, so no B/inst
  can be derived.

Speed:
- Current reader:
  - in-process zlib, liblzma or libbz2 chosen by file suffix
    (`src/tracereader.cc:35-51`);
  - 64 KiB in and out buffers with a memcpy of each
    (`inc/inf_stream.h:197-200, 257, 278`);
  - 127 records per bulk read, then a memcpy into a trivially-copyable
    array (`inc/tracereader.h:87-88, 114-124`).
- Each record becomes an ooo_model_instr that builds 4 std::vectors
  (`inc/instruction.h:122-142`) [P path; cost E].
- CS22 used popen("xz -dc") and one fread per record
  (CS22 `src/tracereader.cc:25-90`).
- No published throughput.

Compression:
- Whatever external codec the user applies, over the whole file; DPC-3
  traces are .xz [P]. The level is not documented. No modeling before
  the codec.

Random access: none. There is no index, and repeat mode reopens the
file (`inc/repeatable.h:36-45`).

Wrong path: none.

Harts: one trace file per simulated CPU (`src/main.cc:90, 113-116`).

Versioning: none (no header, no magic).

Tooling: PIN tracer; cvp2champsim converter
(`tracer/cvp_converter/cvp2champsim.cc`).

License: Apache-2.0 (`LICENSE`).

### 5.2 Techniques not in STF

- Fixed-size records with bulk memcpy reads (new N9).
  - For uatf: possible as an in-memory decoded batch, not as the file
    layout.
  - Cost: raw size, and full reliance on the codec.
- xz/LZMA codec.
  - For uatf: possible as an archival option (O6).
  - Cost: much slower decode than zstd [E].
- Branch target implied by the next record's PC.
  - For uatf: applies when the PC is recoverable.
  - Cost: one record of lookahead.
- Out-of-process decompression through popen.
  - For uatf: tools only.
  - Cost: no seek.

## 6. CVP-1 (Championship Value Prediction)

Surveyed:
- https://github.com/eric-rotenberg/CVP, tag cvp1v6,
  d4cab874081139cf49a1862f59bd7610658bda55 (2019-12-25). The format is
  "explained in the trace reader file" `lib/cvp_trace_reader.h`
  (https://www.microarch.org/cvp1/, accessed 2026-11-30).
- CVP-2, tag cvp2v2.2 6620860424c0874b70d23f543b1fe6e13b0f1e54, keeps
  the same layout. No separate "cvp_trace_reader" repository exists.
- The ISA appears to be AArch64 [E]; the documents read do not state
  it.

### 6.1 Criteria

Content (`lib/cvp_trace_reader.h:44-60`):
- PC u64 and class u8 (9 classes).
- Load/store: effective address u64 and access size u8.
- Branch: taken u8, plus target u64 only if taken.
- Input register count and 1-byte names; output register count and
  names.
- Output values: 8 B for integer or flag registers, 16 B for SIMD.
- Input values are not stored (the reader sets 0xdeadbeef,
  `:325, 335, 345`).
- Store data is not stored. A load's data is its output register
  value.
- No exceptions or CSRs.

RVA23 content:
- One EA per instruction, so no per-element addresses.
- Values are capped at 16 B per register (`:60`).
- No vl/vtype, mask or privilege.

Size [D] from the layout:
- Fixed part 11 B.
- ALU with 2 inputs and 1 integer output: 22 B.
- Load with 1 input and 1 output: 30 B.
- Store with 2 inputs: 22 B.
- Branch: 13 B not taken, 21 B taken.
- Without values: 8 B less per integer output.
- Published counts: 135 public traces of 30M instructions and 2013
  secret traces of 100M [P]
  (https://www.microarch.org/cvp1/slides/cvp_intro.pdf, slide 9,
  2018-06-03). Per-file sizes were not found.

Speed:
- gzstream over zlib with a 303-byte buffer (`lib/gzstream.h:47`).
- One istream::read per field (`lib/cvp_trace_reader.h:425-484`).
- One `new db_t` per instruction piece (`:314`) [P path].
- No published throughput, and no writer in the repository.

Compression: gzip, one stream; level not documented.

Random access: none (variable records, no length field, no index).

Wrong path: none [E]; no field exists.

Harts: single thread.

Versioning: none. An unknown class asserts (`:438`).

License: the reader is public domain (`:4-28`); the bundled gzstream is
LGPL; the simulator is NCSU BSD-style (`lib/cvp.cc:1-20`).

### 6.2 Techniques not in STF

- Output-only register values, with inputs recovered from earlier
  outputs. This is the evidence for O4.
  - Cost: the reader keeps an architectural register file.
- Class-gated optional fields in one record (EA only for loads and
  stores, target only if taken).
  - Cost: no skipping without a full parse.
  - This is O1 by another route.

## 7. Renode ReTrace and Antmicro/Google TBM

Surveyed:
- renode-infrastructure 55ef62e4e24221c0a1e14424eb00bd5486ef4682
  (2026-11-30). Tracer in
  `src/Emulator/Peripherals/Peripherals/CPU/ExecutionTracer/`, written
  ET/ below.
- renode 0dee039b138c9bc1ebd5ee2b8438c2b4bac488ee (2026-11-30). Python
  reader in `tools/execution_tracer/`.
- TBM at https://opensecura.googlesource.com/sim/tbm
  e856704c3e58fe7701913949cb085d38d3c883e0 (2023-05-23). Identical
  tbm/ at github.com/AmbiML/trace-based-model bad6a3e9.
- TBM is a Google project; Antmicro added the Renode side
  (antmicro.com/blog/2023/07/risc-v-co-design-using-trace-based-
  simulation-with-renode-and-tbm/, 2023-07-18). There is no
  github.com/antmicro/tbm.

Three formats:
- F1: the "ReTrace" v5 binary trace.
- F2: Renode text trace.
- F3: TBM FlatBuffers, which TBM consumes.

### 7.1 Criteria

Content:
- F1 per instruction (ET/TraceBinaryWriter.cs:81-103):
  - PC: physical, absolute;
  - opcode length and bytes;
  - optional tagged extras ending with 0x00.
- F1 extras:
  - memory access: op, VA, value, PA;
  - vl and vtype after vset*;
  - AMO pre and post values;
  - selected register values, stored with name strings.
  (ET/TraceFormat.cs:26-33, 52-120, 168-194, 278-298.)
- The tracer discards the access width, so size is not recorded
  (ET/ExecutionTracer.cs:79).
- Encodings are re-read from memory at write time
  (ET/TraceBinaryWriter.cs:140-171).
- F3 (ET/FBInstruction/instruction.fbs:3-20) carries:
  - addr and opcode u32;
  - mnemonic and operand strings;
  - input and output register names;
  - class flags and branch_target (always 0 from Renode,
    ET/TraceBasedModelFlatBufferWriter.cs:201);
  - load and store VA lists;
  - lmul, sew and vl (vl is int16).
- No format carries exceptions, interrupts or privilege.

RVA23 content:
- F1 has VA and PA, and raw vl/vtype at vset* (16 B).
- F3 carries lmul/sew/vl forward to every vector instruction
  (ET/TraceBasedModelFlatBufferWriter.cs:165-180). TBM treats
  loads[] and stores[] as one address per element
  (tbm/vector_pipe.py:88-100).
- Whether Renode reports one hook call per element is not documented.

Size:
- F1 header is 10 B [P] (reader.py:38).
- F1 per instruction on RV64 [D]: 14 B for a 32-bit instruction
  (8 + 1 + 4 + 1); 12 B for RVC.
- A memory access adds 26 B (25 B payload [P], `reader.py:39`, plus
  the type byte), so a load is 40 B.
- F3 is about 140 B/inst [E], with strings per dynamic instruction.
- No published sizes.

Speed:
- Only qualitative: binary "is faster to encode and produces smaller
  output files" [P]
  (renode.readthedocs.io/en/latest/execution-tracing/, updated
  2026-11-30).
- Write path:
  - an async writer thread fed by a BlockingCollection of blocks
    (ET/ExecutionTracer.cs:210-220, 325-346);
  - one heap object per memory access (`:83`);
  - an LLVM decode behind a 100,000-entry LRU cache;
  - a 10,000 B buffer.
- Read:
  - the F1 Python reader reads byte by byte per field (reader.py:
    202-259);
  - TBM builds one dataclass per instruction
    (tbm/functional_trace.py:122-134).

Compression: optional whole-stream .NET GZipStream at
CompressionLevel.Fastest (ET/TraceWriter.cs:26-33) [P]. TBM opens F3
without decompression (tbm/tbm.py:293-297).

Random access:
- F1: none.
- F3: frames are length-prefixed but have no index.
  `--instructions N:M` still decodes every frame
  (tbm/functional_trace.py:91-105).

Wrong path: none.

Harts: one tracer and one file per CPU; no hart field.

Versioning:
- F1 has a version byte, and the reader accepts only 5
  (reader.py:94-96).
- F1 records have no length field.
- TBM's gentrace-renode.py expects ReTrace v2 (`:44-48`), so it cannot
  read current traces [D].

License: Renode is MIT; TBM is Apache-2.0.

### 7.2 Techniques not in STF

- Asynchronous writer thread with a bounded queue (new N6).
  - Cost: memory, and stale reads if encoding is deferred.
- File-level field-presence modes declared in the header (PC only,
  opcode only).
  - Cost: content loss when used.
- VA and PA in one memory record.
  - STF can do this only with page walks.
- Length-prefixed frames, skippable without decoding.
- Whole-stream gzip Fastest: weaker than STF chunks; not recommended.
- FlatBuffers with strings: large per instruction (~140 B [E]).
  Rejected for uatf.

## 8. gem5 elastic traces and protobuf instruction traces

Surveyed: gem5 tag v25.1.0.1, c8222cc67a399bfc01e8658dd14b30d5bfd634f9
(2026-04-21). Files:
- container: src/proto/protoio.{hh,cc};
- elastic trace: src/cpu/o3/probe/elastic_trace.{hh,cc} and
  src/proto/inst_dep_record.proto, replayed by src/cpu/trace/
  trace_cpu.*;
- InstPBTrace: src/cpu/inst_pb_trace.cc and src/proto/inst.proto.

Protobuf defaults come from protobuf v21.12, f0dc78d7 (2022-12-12).
gem5 does not pin a version.

### 8.1 Criteria

Content:
- G5E records (inst_dep_record.proto:63-83):
  - seq_num, type (LOAD/STORE/COMP) and pc;
  - p_addr and optional v_addr;
  - size and request flags;
  - rob_dep[] and reg_dep[] as absolute seq numbers;
  - comp_delay and weight.
- G5E carries no encoding, register numbers or values, memory data,
  exceptions or CSRs. Faulting and NOP instructions are dropped
  (elastic_trace.cc:337, 366-378).
- Replay does not execute: requests are issued "without performing
  real execution of micro-ops" (trace_cpu.hh:73-74).
- G5I (inst.proto:51-115): pc, inst (fixed32) or inst_bytes, cpuid,
  tick (fixed64), opClass, and mem_access[] of {addr, size, flags}.

RVA23 content:
- None of the vector, mask, vl, privilege or trap items.
- G5I's repeated mem_access could hold per-element accesses [E].

Size [D], from protobuf wire rules: a 1 B tag for field numbers 1-15
and a varint per value (protobuf.dev/programming-guides/encoding,
accessed 2026-11-30). The files are proto2 with no packed repeated
fields (inst_dep_record.proto:36, 76, 78).
- G5E COMP record with one dependency: about 20 B, of which 6 B (30%)
  is tags and the length prefix.
- G5E LOAD record: about 30 B. Each extra dependency is about 5 B,
  because seq numbers are absolute.
- G5I: about 24 B per instruction plus 12-14 B per access.
- No published B/inst or file sizes. The SAMOS 2016 paper is closed
  access and was not read.

Speed:
- Published: replay is "6-8 times" faster than detailed O3 at "83-93%"
  accuracy (arXiv:2007.03152v2, sec. 2.8) [P]. That is simulator
  speed, not I/O.
- Path, per message:
  - a new CodedOutputStream or CodedInputStream, a varint length and
    a generated parse (protoio.cc:86-100, 186-198);
  - capture allocates on the heap and uses unordered_map and list
    entries per instruction (elastic_trace.cc:236, 394);
  - replay allocates one heap GraphNode per record
    (trace_cpu.cc:1236-1295).

Compression:
- gzip through protobuf GzipOutputStream with default options:
  Z_DEFAULT_COMPRESSION (level 6 per the zlib manual), window 15,
  64 KiB buffer, one stream per file (protoio.cc:58-60;
  protobuf gzip_stream.cc:48, 200-204, 240-243) [P].
- The magic "gem5" is written inside the gzip stream
  (protoio.cc:57-68).
- No delta coding; ticks, seq numbers and addresses are absolute.
  comp_delay is the only relative field.
- Filtering: COMP records that nothing depends on are dropped, and a
  weight count on the next record stands in for them
  (elastic_trace.cc:795-799, 856-870).

Random access: none. reset() rewinds to the file start
(protoio.cc:171-179).

Wrong path:
- G5E: squashed loads that issued a request are written with
  commit=false (elastic_trace.cc:312-324). Otherwise correct path only.
- G5I: none.

Harts:
- G5E is fatal with more than one thread, and writes one file per CPU
  (elastic_trace.cc:75-86).
- G5I uses one shared stream with a cpuid field
  (inst_pb_trace.cc:55, 160).

Versioning:
- The header has a ver field, written as 0.
- Protobuf optional fields give extensibility.
- The tick_freq mismatch check can never run (trace_cpu.cc:1213-1219).

License: BSD-3-style (LICENSE:4-8).

### 8.2 Techniques not in STF

- Varint integers with per-field tags.
  - For uatf: only for small counts or deltas.
  - Cost: tags take about 30% of a 20 B record [D], plus a branchy
    decode. Rejected as a per-instruction layout.
- Length-prefixed messages.
  - Gain: lets readers skip unknown records.
  - Cost: 1 B per record. See N10.
- Dependency records and lossy filtering.
  - Not applicable: uatf is a functional trace.

## 9. DynamoRIO drmemtrace

Surveyed: https://github.com/DynamoRIO/dynamorio
f3a099542b9b37f906981b151a3199866107c486 (master, 2026-11-30; newest
release tag release_11.3.0-1), sparse clone. Abbreviations:
- TE: clients/drcachesim/common/trace_entry.h
- OPT: clients/drcachesim/common/options.cpp
- R2T: clients/drcachesim/tracer/raw2trace.cpp
- RD: clients/drcachesim/reader/reader.cpp
- ZFR: clients/drcachesim/reader/zipfile_file_reader.cpp
- DOX: clients/drcachesim/docs/drcachesim.dox.in
- DBG: api/docs/debug_memtrace.dox
- MTW: api/docs/multi_trace_window.dox

There is no RISC-V file-type flag (TE:1192-1365). The final format is
covered here; the raw format is covered where it matters.

### 9.1 Criteria

Content:
- trace_entry_t {u16 type, u16 size, 8 B addr-or-encoding}
  (TE:1007-1023).
- Instruction record: PC, with the length in size.
- Encodings go in TRACE_TYPE_ENCODING records, the first time a PC
  appears in a chunk (R2T:2040-2045, 3812-3817).
- Conditional branch direction is part of the record type
  (TE:288-298). Indirect targets go in a marker (TE:600-606).
- Data accesses: VA and size (TE:143-165).
- Not carried: register numbers (decode only), register values,
  memory data (memref.h:141-150), CSRs.
- Kernel events and signals: KERNEL_EVENT and KERNEL_XFER markers
  (TE:336-356). A faulting instruction becomes an
  UNCOMPLETED_INSTRUCTION marker (TE:760-768).

RVA23 content:
- One READ or WRITE record per element, as done for x86 gather and
  scatter (R2T:2071-2085).
- Masked-off elements can appear as SKIPPED_MEMREF markers
  (TE:821-837).
- VA by default, plus PA/VA marker pairs with -use_physical
  (OPT:286-300).
- No privilege value and no vl/vtype. The nearest is the SVE vector
  length marker (TE:687-700).
- User markers are free above 100 (TE:846-847).

Size:
- 12 B per entry [P] ("trace_entry_t is 12 bytes", DBG:85).
- 12 B per instruction plus 12 B per access [D]. An indirect branch
  adds 12 B. Encodings cost 12 B per distinct PC per chunk [D].
- Raw tracer entries are 8 B [P] (DBG:49). One PC entry covers a whole
  basic block of up to 126 instructions (TE:1078, 1150-1161).
- "assume an average of 2 dynamic instructions per raw entry" [P]
  (MTW:114-115), about 4 B/inst raw [D]. The same passage's "5GB" per
  10-billion-instruction window matches the entry count, not bytes
  (40 GB at 8 B) [D]. The document does not say which is meant.
- No published compressed B/inst.

Speed:
- Published: "50x overhead while tracing" (MTW:171-172). "Offline
  tracing overhead is dominated by writing out the raw trace data"
  (DOX:1406-1408).
- lz4 and snappy_nocrc are "generally performance wins even for an
  SSD, while gzip or zlib slow things down" (DOX:1378-1382) [P].
- Read path:
  - a fixed trace_entry_t buf[4096] per read (ZFR:70-115), 49,152 B
    [D];
  - one memref_t per record;
  - one unordered_map lookup by PC and a memcpy of up to 15 B per
    instruction (RD:215-248);
  - no per-record allocation.

Compression:
- Raw files: lz4 by default, at level 0 or negative "acceleration";
  snappy, gzip and zlib are options (OPT:464-493).
- Final files: zip by default, one component per chunk named
  "chunk.NNNNNNNN", deflated at Z_DEFAULT_COMPRESSION
  (zipfile_ostream.h:117-118). Alternatives: zstd at level 3 with
  checksum and a 2 MB window (zstd_ostream.h:57-66), lz4 frame, or
  gzip (OPT:494-506).
- Chunk size: -chunk_instr_count, default 10,000,000 instructions,
  minimum 1000 (OPT:145-165) [P].
- Raw format modeling:
  - block-level PC entries holding a module index and offset
    (TE:1418-1430);
  - addresses whose base register is unchanged are elided and rebuilt
    by raw2trace (instru_offline.cpp:722-745, 1033-1077).

Random access:
- Chunks are self-contained. Each re-emits the record ordinal,
  timestamp, cpu and every encoding it uses, and ends with a footer
  marker (R2T:3719-3817).
- The reader skips whole zip components with no separate index
  (ZFR:181-261).
- "zstd does not support fast skipping" (OPT:499-502).

Wrong path:
- Retired instructions only (DOX:94-95).
- The scheduler speculation API only feeds nops; the trace and binary
  modes are not implemented (speculator.cpp:70-81, DOX:1859-1862).

Harts:
- One file per thread. Cross-thread order comes from TIMESTAMP and
  CPU_ID markers at each buffer flush (DBG:41-43).
- Core-sharded output is available through record_filter
  (TE:1313-1322).

Versioning:
- TRACE_ENTRY_VERSION 8 (TE:125-127) and OFFLINE_FILE_VERSION 13
  (TE:1181-1182).
- File-type bits (TE:1191-1349).
- Oldest supported raw version 2 (TE:1163).

License: BSD (api/docs/license.dox:42-51).

### 9.2 Techniques not in STF

- Encoding stored once per PC per chunk (new N1).
  - For uatf: directly applicable.
  - Cost: a PC-to-encoding map in the reader, reset per chunk;
    self-modifying code needs an is-new flag (RD:215-237).
- Branch direction folded into the record type; only indirect targets
  stored (part of O3a).
  - Cost: direct targets come from decoding.
- Self-contained chunks that re-emit decode state (new N5; extends
  O12).
- Fast codec at capture, strong codec for the archive (new N8).
  - Cost: two codec dependencies and a conversion pass.
- Fixed 12 B records read into a fixed batch buffer (N9).
- Block-level PC entries and base-register address elision, both
  raw-format only.
  - For uatf: only with a post-processing pass and the code image.
- Masked-off element markers (content, not compression).

## 10. Sniper SIFT

Surveyed:
- snipersim main 7500506e593f316f751d52008679a0eefec534d7 (2026-11-02),
  Sniper 9.0, files under sift/.
- The Spike SIFT writer from the CARRV 2018 port: nus-comparch/
  riscv-isa-sim branch sift, fa0c394bfa5e97ed19042bb7e57ae3a43fd6028c
  (2018-06-02). Paper:
  https://carrv.github.io/2018/papers/CARRV_2018_paper_7.pdf.
- Sniper 9.0 removed the Spike and rv8 paths; its RISC-V producer is
  now a QEMU plugin (CHANGELOG:7-13).

### 10.1 Criteria

Content:
- The PC is implied for sequential instructions. It is explicit in the
  extended record after any discontinuity (sift_writer.cc:421-472).
- Code bytes are sent once per 4 KiB page (sift_format.h:46,
  sift_writer.cc:386-414), or once per address whenever they change
  (IcacheVariable, sift_writer.cc:327-367). The dynamic record holds
  only the length.
- Register numbers, access size and direction come from decoding
  (trace_thread.cc:588-595, 970-1020).
- Up to 2 virtual addresses per instruction (sift.h:13).
- Not carried: register values, memory data, exceptions, CSRs.
- Syscalls, thread events, magic instructions and emulated rdtsc and
  cpuid values are separate "Other" records (sift_format.h:119-232).
- The Spike writer does not log serializing instructions (CSR writes,
  execute.cc:98-101 on the sift branch) and does not flag jal or jalr
  as branches [P].

RVA23 content:
- The QEMU plugin merges vector accesses into at most 32 spans of
  {addr, size, is_write} (sift.h:16-22, sniper_qemu.cc:876-935).
  Element order and mapping are lost.
- No mask, vl/vtype, privilege or trap.
- PA is available only as page mappings (sift_writer.cc:1391-1420).

Size (sift_format.h:77-105):
- Simple record: 1 B (length 4 bits, address count 2 bits, branch,
  taken) plus 8 B per address [P]. A sequential non-memory instruction
  is 1 B, a load 9 B [D].
- Extended record: 10 B (1 + 1 + 8) plus addresses [D].
- Code page: 4110 B per page [D] (6 + 8 + 4096).
- File header: 16 B [D].
- No published B/inst.

Speed:
- No published rates.
- Write: 1-3 write() calls per instruction, each a deflate() when
  compressing, plus a hash lookup per code page (sift_writer.cc:
  387-470, zfstream.cc:85-104) [P path].
- Read:
  - a 1-byte peek, then a read per field, each an inflate()
    (sift_reader.cc:352-948, zfstream.cc:133-175);
  - decode once per static instruction;
  - a predicted-successor pointer skips the hash lookup
    (sift_reader.cc:1180-1186: "Lookup in a large unordered_map is
    quite expensive").

Compression:
- zlib deflate at level 9, one stream for the file after the
  uncompressed 16 B header, with no flush points (zfstream.h:53-54,
  zfstream.cc:74, 101) [P].
- Compression is off when response pipes are used
  (recorder_control.cc:426).

Random access: none. The only regions are separate files every N
instructions (-b, recorder_base.cc:141-145).

Wrong path: none.

Harts:
- One file per thread. Stored traces are single-thread only
  (recorder_control.cc:385-390).
- Cross-thread order is kept only over the live pipe protocol.

Versioning:
- No version field. Unknown option bits are rejected
  (sift_reader.cc:305-310).
- Unknown "Other" records are skipped by their u32 size
  (sift_reader.cc:857-866).

License: MIT LICENSE plus a non-commercial LICENSE.academic. Which one
covers sift/ is not stated.

### 10.2 Techniques not in STF

- Code bytes once per page or per changed address (N1).
  - Cost: a writer hash lookup per page, and invalidation for
    self-modifying code (sift_writer.h:19-57).
- 1-byte sequential instruction record with the PC implied (part of
  O1/O3a).
  - Cost: the reader must decode to get size and register numbers.
- Taken-branch target folded into the next record's explicit PC.
  - Cost: about the same as STF's target record.
- Reader decodes once per static instruction and uses a successor
  pointer (new N7).
- Skippable "Other" records carrying a size (N10).
- Whole-stream zlib-9 and per-field deflate calls: worse than STF.

## 11. RISC-V E-Trace

Surveyed: https://github.com/riscv-non-isa/riscv-trace-spec HEAD
6e56740cebb9254b43963017cd5b2542819274e6 (2026-11-12).
- The spec text is identical to tag v2.1, ffb6bb7 (ratified,
  header.adoc:6-8).
- v2.1 is v2.0 plus the Standard Support Packet, Implicit Return and
  MMA/CAS data trace extensions (extensions.adoc:2, 67, 317).
- Python reference models are in referenceFlow/scripts/.

### 11.1 Criteria

Content:
- Branch trace only. "The trace only needs to contain whether branches
  were taken or not, the addresses of taken indirect jumps, or other
  program counter discontinuities" (branchTrace.adoc:47-50).
- The decoder needs "an offline copy of the program binary", and
  E-Trace is unsuitable for self-modifying programs
  (branchTrace.adoc:14-17).
- No encodings, register numbers or values.
- Trap packets carry ecause, an interrupt flag, thaddr, address and
  tval (payload.adoc:150-189).
- The optional data trace carries load/store address, size and data,
  atomics, and CSR address, data and operand
  (dataTracePayload.adoc:57-77, 226-255, 439-492).

RVA23 content:
- Privilege and context are in sync packets (payload.adoc:89-95).
- The MMA format of the MMA/CAS extension covers vector multi-memory
  access (extensions.adoc:326, 343-346). Element semantics are in the
  separate Hart to Trace Interface spec, which was not surveyed.
- Base data packets do not support Vector (dataTracePayload.adoc:35).
- No mask, vl or vtype.
- VA versus PA is not documented.

Size:
- Bit-packed, variable-length packets with sign-based trimming of
  upper bits (payload.adoc:28-39).
- A full branch map packet is 2 + 5 + 31 = 38 bits, which pads to 5 B,
  or 1.29 bits per branch [D].
- An RV64 sync packet is about 9 B [D]. The worked examples give 5, 10
  and 9 B packets [P] (fragmentCodeAndTransport.adoc:56-59).
- The spec publishes no bits per instruction.

Speed:
- Hardware encoder; no software rate is published.
- The decoder walks every instruction in the image (decoder.adoc).

Compression:
- Modeling only, with no codec:
  - sequential instructions and inferable targets are omitted;
  - branch maps of 1/3/7/15/31 bits (payload.adoc:590-600);
  - addresses are deltas from the last reported address
    (branchTrace.adoc:172-184);
  - implicit return by counter or stack (branchTrace.adoc:231-269);
  - a 2-bit branch predictor that sends counts of correctly predicted
    branches (branchTrace.adoc:271-311);
  - a jump-target cache index (branchTrace.adoc:313-342).
- Data trace: after each sync the first access of each size is sent
  in full. After that the address is a delta from the previous access
  of the same size, and data is XOR, delta or full, whichever is
  smaller (dataTracePayload.adoc:186-213).

Random access:
- Periodic sync packets reset the predictor, the jump cache and the
  call counter (branchTrace.adoc:251-252, 310-311, 341-342).
- Resynchronization uses zero runs or block alignment
  (payload.adoc:41-59).
- No index.

Wrong path: none (retired only, introduction.adoc:113-115).

Harts: one encoder per hart; source ID in the encapsulation
(fragmentCodeAndTransport.adoc:101-127).

Versioning:
- The support packet carries mode and option bits
  (extensions.adoc:25-64).
- Format-0 subformats are reserved for new efficiency formats
  (payload.adoc:778-790).

License: CC-BY-4.0; the reference models are BSD-2-Clause.

### 11.2 Techniques not in STF

- Static-image inference: no per-instruction record.
  - For uatf: only if the reader holds the code image or an in-file
    code table (N1).
  - Cost: fails on self-modifying code; the reader walks instructions.
- 1-bit branch outcomes instead of 9 B targets (O3a).
  - Cost: needs instruction class per PC.
- Implicit return, branch predictor and jump-target cache, mirrored
  in writer and reader (new N2).
  - Cost: shared state reset at sync points; the model must be frozen
    in the format definition.
- Per-size address delta, with data sent as XOR, delta or full,
  whichever is smaller (new N3, for O3b and O5).
- Static options in a support packet instead of per record (part of
  O1).

## 12. RISC-V N-Trace

Surveyed: https://github.com/riscv-non-isa/tg-nexus-trace HEAD
28f6ef9be6a41625f34d401695349cdb04e11e5f (2026-11-12).
- docs/RISC-V-N-Trace.adoc is identical to tag 1.0_Ratified f117773
  (ratified 2024-11-21).
- Reference C code is in refcode/c/. Published compression results
  are in refcode/c/examples/all/, last changed at commit e0f02c6
  (2025-01-02).

Citations below are to RISC-V-N-Trace.adoc unless marked.

### 12.1 Criteria

Content:
- Branch trace only, with the binary needed to decode (:1983-1987).
- The I-CNT field counts 16-bit units retired since the last message
  (:1226-1240).
- HIST holds branch history bits (:1178-1223).
- U-ADDR is an XOR with the last reported address (:1156-1157).
- B-TYPE marks an exception or interrupt with the handler address
  only: cause and tval "are not reported" (:327-330, 688-693).
- No data trace in 1.0 (trTeDataImplemented must be 0, :558-559).

RVA23 content:
- The Ownership message carries V, PRV and context (:751-808).
- Addresses are "virtual addresses" when VM is enabled (:1154).
- No vector, memory or mask content.

Size:
- Each byte has 6 data bits and 2 MSEO bits (:340), so framing costs
  25% [D].
- A full 31-branch history message is 7 B, or 1.81 bits per branch
  [D].
- Published results (refcode/c/examples/all, commit e0f02c6) [P].
  "Average HTM mode compression is better than 0.2 bits/instruction"
  (README.md:9). Per file:
  - CoreMark, 33.4M instructions: 0.294 bits/inst (all.txt:1).
  - Dhrystone: 0.282 bits/inst (all.txt:2).
- Aggregates over the 32 programs and 101.2M instructions [D]:
  - best settings: 0.220 bits/inst;
  - base history mode: 0.440;
  - per-branch mode: 1.400.
  "HTM mode provides 3.3X improvement over BTM" and implicit return
  plus repeat detection give "almost 2X gain" (README.md:13-14).
- Secondary [P]: CTTE (arXiv 2608.18170v1) reports 0.21-4.90
  bits/inst across workloads, about 3 for an idle OS, and 1.70 for the
  reference encoder on a Linux window. It quotes the task group set as
  0.229, against 0.220 derived here; the cause of the difference is
  not known.

Speed:
- No software rates.
- The reference decoder reads one byte per fread
  (refcode/c/NexRvDeco.c:493).

Compression:
- Modeling only:
  - I-CNT run lengths;
  - history bits;
  - XOR addresses with leading zeros trimmed;
  - implicit-return stack up to 32 deep (:1541-1575);
  - repeated history and repeated-branch counts (:1578-1641);
  - sequential-jump optimization (:1516-1538).
- No codec.

Random access: sync messages "MUST fully reset the encoder state"
(:1375). No index.

Wrong path: none.

Harts: a SRC field of up to 12 bits in every message (:417-419); the
trace funnel merges streams.

Versioning: TCODE values 56-62 are vendor, the rest reserved
(:621-622); protocol version controls (:533-535).

License: CC-BY-4.0; refcode is ISC-style.

### 12.2 Techniques not in STF

Same family as E-Trace (section 11.2). Additional techniques:
- Run length (I-CNT) instead of per-instruction records (O3a).
- Repeat detection for loops (part of N2).
  - Cost: a pattern detector in the writer.
- Source-ID multiplexing of harts in one stream.
  - Cost: SRC bits per record or block.
- MSEO self-synchronizing bytes.
  - Cost: 25% overhead. Unneeded when there is a chunk index [E].

## 13. Spike commit log (--log-commits)

Surveyed: upstream https://github.com/riscv-software-src/riscv-isa-sim
7df94dc089650d157b48cfb2f6bf935166fc6124 (2026-11-29).
- The local ext/ua-spike default branch (HEAD ca279a66) has the same
  commit-log code.
- Condor's origin/vendor/condor-devel differs: it logs load data
  (condor:riscv/mmu.cc:330) and shares the log with Spike-STF.

Paths below are riscv/<file> at upstream.

### 13.1 Criteria

Content:
- One text line per committed instruction, written by fprintf in
  commit_log_print_insn (execute.cc:62-151):
  - core id;
  - privilege (0/1/3, no V bit);
  - PC as 16 hex digits;
  - encoding;
  - destination writes from a std::map keyed (reg<<4)|type, printed
    in key order, keeping only the last value written to each register
    (decode_macros.h:27-44).
- CSR writes print as " c768_mstatus 0x..." (execute.cc:128-129).
- Loads print the address only. The value is logged as 0 and not
  printed (mmu.cc:329-330, execute.cc:139-142).
- Stores print address and data, split into 8 B pieces
  (mmu.cc:425-430).
- Source registers are not logged.
- A trapping instruction has no line, and commit_log_reset drops the
  trap's CSR writes (execute.cc:10-15, 166-193). A trap shows only as
  a PC jump and a privilege change. Exception lines appear only with
  -d/-l (processor.cc:413-426).

RVA23 content:
- Vector instructions get a " e<sew> m<lmul> l<vl>" prefix
  (execute.cc:118-125).
- Each written vector register prints in full at VLEN width
  (execute.cc:101-104, 133).
- One " mem" entry per element, in element order, for unit-stride,
  strided, indexed and segment forms (v_ext_macros.h:1240-1357).
  Masked-off elements are absent.
- vl and vtype writes are logged through vector_csr_t::write_raw
  (csrs.cc:1786-1790). A fault-only-first vl change therefore shows
  as a vl write (v_ext_macros.h:1365-1388).
- VA only.

Size [D], RV64 lines:
- ALU with a destination: 67 B. Compressed ALU: 63 B.
- Branch: 44 B.
- ld: 90 B. sd: 86 B.
- vle32.v at VLEN 128 with vl 4: 214 B.
- A typical mix is 60-90 B/inst [E].

Speed:
- Several fprintf calls per line.
- Logging forces the slow path (execute.cc:199-203) and stops TLB
  caching (mmu.cc:470-473). Condor Spike-STF does the same while
  tracing (section 1).
- Reading means parsing text.
- No published rates.

Compression: none built in.

Random access: none.

Wrong path: none.

Harts: core id on every line. Harts interleave in 5000-instruction
quanta (sim.h:78, sim.cc:366-385).

Versioning: none.

License: BSD-3-style (LICENSE:1-5).

### 13.2 Techniques not in STF

None for compression or I/O. This is the content source for
Spike-STF and, presumably, for ua-spike's uatf writer. It shows which
items Spike can supply cheaply:
- PC, privilege and encoding;
- destination values;
- CSR writes;
- per-element addresses;
- vtype summary.

It also shows which items need new hooks:
- source values;
- load data (upstream only; Condor has it);
- trap cause and CSRs;
- the V bit;
- PA;
- the mask value.

## 14. Columnar and message containers as carriers

Surveyed:
- apache/parquet-format 5baa8669703fb887f8a0127678f66582800e25bc
  (2026-11-30; pom 2.15.0-SNAPSHOT).
- apache/arrow bda07c4627d0008aaff4748bc56884bc406ff1e3 (2026-11-30);
  Columnar.rst format version 1.5.
- protobuf documentation, protocolbuffers.github.io
  7712b0c36f911534ef07b755900aa142efc39b9f (2026-11-19).

None of these carries trace semantics. Each carries whatever schema is
defined, so content, RVA23, wrong-path and hart support are "schema-
defined".

### 14.1 Parquet

Layout:
- File: "PAR1", row groups of column chunks, then a Thrift footer and
  a 4 B footer length (README.md:72-111).
- A page is the unit of encoding and compression (README.md:79-90).

Encodings:
- DELTA_BINARY_PACKED: blocks that are multiples of 128 values,
  miniblocks of 32, zigzag minimum delta, bit width per miniblock
  (Encodings.md:201-235).
- BYTE_STREAM_SPLIT: a byte transpose with no size change that helps a
  later codec (Encodings.md:367-383).
- RLE_DICTIONARY and DELTA_BYTE_ARRAY (Encodings.md:76-87, 345-356).
- Codecs, set per column chunk: ZSTD, LZ4_RAW, SNAPPY, GZIP, BROTLI
  (Compression.md:34-101; parquet.thrift:684-693, 934).

Size [D]: PC deltas of +4 cost 5 B per 128 instructions (0.04 B/inst).
Mixed +2/+4 deltas cost 0.16 B/inst.

Seek:
- The optional page index gives per-page min/max and first_row_index
  (PageIndex.md:59-95, parquet.thrift:1250-1283).
- Variable-count items use repetition and definition levels
  (README.md:166-200).

Streaming write:
- The footer is written at close. "If an error happens while writing
  the file metadata, all the data written will be unreadable"
  (README.md:237-240).
- 512 MB-1 GB row groups are recommended, at the cost of more
  buffering (README.md:251-262).

Speed: no published rates in the spec.

License: Apache-2.0.

### 14.2 Arrow IPC

Layout:
- Record batches in 8-byte-aligned messages (Columnar.rst:1235-1315).
- The stream format needs no footer. The file format adds a footer for
  random access to batches (:1476-1541).

Compression:
- Optional lz4-frame or zstd per buffer, with a -1 length meaning
  "left uncompressed" (:1402-1437).
- No delta or bit-packing encodings.

Versioning: format version per message (:1258-1260).

Speed: none published.

License: Apache-2.0.

### 14.3 protobuf

Encoding:
- Varint and zigzag integers. Tag = (field << 3) | wire type, 1 B for
  fields 1-15 (encoding.md:56-130; proto3.md:85-88).
- No container: streams must length-prefix each message
  (techniques.md:25-35). The documentation warns against messages
  over 1 MB (techniques.md:37-41).
- No compression, index or seek.
- An example per-instruction message is 8-15 B [D].

License: BSD-3-style.

### 14.4 Fit for uatf

- Columnar separation (O2), delta bit-packing and byte transposition
  (new N4) are what the containers offer.
- A trace has a variable number of accesses and elements per
  instruction. That needs repeated levels or per-kind tables, and a
  per-instruction reader must reassemble rows across columns [E].
- Parquet's write-at-close footer and row-group buffering conflict
  with crash-tolerant streaming capture.
- Arrow IPC streaming avoids that but has no value encodings.
- protobuf adds tags and offers no container.
- Verdict [E]: use the techniques inside a purpose-built chunk; do not
  use these containers as the uatf file.

## 15. STF (reference)

See misc/uatf_survey_stf.md for all STF detail. Two corrections found
during this survey are reported in the P_UATF-02 RESULTS block, and
that file was not edited:
- vl/vtype under Spike-STF R.
  - Section 2.2 there says Spike-STF never writes vl/vtype because
    "write_raw ... is not logged".
  - In fact vl and vtype are vector_csr_t, whose write_raw calls
    log_write (condor:riscv/csrs.cc:1593-1597). log_special_write
    records it when STF commits are enabled (:67-70).
  - set_vl writes both through write_raw
    (condor:riscv/vector_unit.cc:75-89).
  - So with R, vsetvl* emits vl and vtype as INTEGER register records
    numbered by CSR address, like other CSRs. Without R they are
    absent.
- Required records. The stf_lib reader requires ISA, IEM and FORCE_PC
  in the header (lib/stf_reader.cpp:17-20). Table 1.2 there marks
  FORCE_PC "O" and ISA/IEM "R*". TRANSACTION is at least 20 B, not
  18+ (section 16).

## 16. STF specification versus stf_lib da90b0d

Compared:
- https://github.com/sparcians/stf_spec at
  24e1403109fca1cc961af4c39bcb885c349b017a (2026-06-04, tag v1.7);
  the `spec:` prefix below.
- ext/stf_lib at da90b0d, as described in misc/uatf_survey_stf.md
  section 1.

Encoding differences:
- EVENT ID width.
  - Spec: always 64 bits, bits 0-62 the ID and bit 63 interrupt
    (spec:records/event-record.yml:8-29); changelog v1.5
    (spec:stf-spec.adoc:45-47).
  - stf_lib: 32 or 64 bits selected by the STF_CONTAIN_EVENT64
    feature bit (stf_record_types.hpp:1228-1250, 2499-2503). The
    writer sets the bit only for RV64 (lib/stf_writer.cpp:127-133), so
    stf_lib RV32 traces do not conform to v1.5+.
- EVENT bit 62. stf_lib uses it as a SPECIAL flag that encodes
  MODE_CHANGE (stf_record_types.hpp:1050-1054, 1094). The spec has no
  such bit and gives MODE_CHANGE no value.
- INST_REG metadata.
  - Spec: 2-bit operand type plus 2 reserved bits
    (spec:records/inst-reg-record.yml:11-33).
  - stf_lib: decodes 4 bits (stf_reg_def.hpp:45-47, 251-264). The
    bytes are the same for valid values.
- INST_REG vector data.
  - Spec: exactly VLEN bits (inst-reg-record.yml:37-46).
  - stf_lib: rounds up to whole u64 words
    (stf_record_types.hpp:1661-1678).
  - The spec refers to a register encoding table it does not contain.
    Register numbering exists only in stf_reg_def.hpp.
- Bus master initiator enum. Spec 0 Core .. 6 ACCEL
  (bus-master-access-record.yml:14-24); stf_lib 0 INVALID, 1 CORE ..
  6 ICN, with no ACCEL (stf_enums.hpp:47-58). Every value is off by
  one.
- Byte order and packing: the spec is silent. stf_lib is packed and
  host-endian.

Record set and field order:
- Same 27 descriptor codes.
- Only the names of 240/241 differ: spec STF_INST_32/16, stf_lib
  STF_INST_OPCODE32/16 (stf_descriptor.hpp:65-66).
- The spec reserves 255.
- No field-order difference in any record.

Required and ordering rules:
- The spec makes COMMENT, PROCESS_ID_EXT, INST_REG, INST_MEM_ACCESS,
  ISA, IEM and FORCE_PC mandatory. stf_lib enforces only ISA, IEM and
  FORCE_PC, in the reader (stf_reader.cpp:17-20).
- The spec allows one or more TRACE_INFO_FEATURE records. stf_lib
  rejects more than one (stf_reader.cpp:69).
- The spec's at-most-once-per-instruction limits on IEM, PC_TARGET and
  PAGE_TABLE_WALK are not enforced (stf_writer.cpp:184).
- The spec's own PAGE_TABLE_WALK text allows several per instruction.
- The stf_lib writer imposes a full header order. The spec fixes only
  IDENTIFIER first, VERSION second, ISA before IEM, and END_HEADER
  last.

Versions:
- The spec is v1.7, which only adds documented rules
  (stf-spec.adoc:37-40).
- stf_lib writes 1.6 (stf.hpp:26-28). Its oldest-supported constant
  1.2 is never checked by the reader.

Enums:
- ISA, IEM, register type, operand type and memory access type are
  identical.
- Event names: the spec has INT_HOST. stf_lib adds DOUBLE_TRAP,
  SOFTWARE_CHECK, HARDWARE_ERROR, INT_COUNTER_OVERFLOW,
  INT_PLATFORM_0, and custom and reserved ranges
  (stf_record_types.hpp:1061-1150).
- Feature-bit values, generator codes and the register map exist only
  in stf_lib.

Container: the spec leaves compression unstandardized
(stf-spec.adoc:165-168). The whole .zstf layout is stf_lib-only.

Spec defects found:
- Bit-range typos in TRACE_INFO, CLOCK_ID and EVENT metadata.
- PROTOCOL_ID is 8-bit but lists 0xFFFF as reserved.
- The PTE and MICROOP feature bits are placed in "STF_TRACE_INFO".
- The ProtocolId mandatory tag is lost through a name typo in
  gen-record-order.py:71.

For uatf: STF interoperability is defined by stf_lib, not by the
spec.

## 17. Determination detail

### 17.1 Baseline and like-for-like rule

- The baseline is zstd-3 .zstf from a correct STF writer carrying the
  same content as uatf.
- Spike-STF defects (misc/uatf_survey_stf.md 4.3) are not counted as
  uatf gains.
- STF cannot carry a memory address without its data (note 2 in
  1.2 there). An address-only uatf mode would be smaller because it
  holds less. That is a capability difference, not a compression gain,
  and is excluded from the ranges.
- STF figures used [E]: 0.3-1 B/inst compressed for base, 3-6 for M
  and 4-8 for M+R (misc/uatf_survey_stf.md 2.3).

### 17.2 Compression

Verdict: LIKELY.

Estimated gains [E]:
```
Content                  Gain vs zstd-3 STF   Basis
------------------------ -------------------- ---------------------------
Instructions only        2-6x                 N-Trace 0.22-1.7 b/i [P,D];
                                              STF 0.3-1 B/inst [E]
M (addresses + data)     1.3-2.5x             address and value modeling,
                                              no published bits/access
M+R (+ dest registers)   1.2-2x               values near incompressible
```

Techniques ranked by estimated gain on mode M [E]:
1. Address modeling (O3b) with per-field streams (O2), delta
   bit-packing and byte transposition (N4): 1.2-2x on the address
   stream.
   - O2 and O3b overlap; both remove the same address redundancy.
   - The pair is one range, not a product.
2. Code table and control-flow modeling (O3a, N1, N2): 2-6x on the
   instruction and target stream. That stream is an estimated 15-35%
   of compressed M bytes, so about 1.1-1.3x overall.
3. Value modeling (O5) with choose-smaller XOR/delta per access size
   (N3): 1.1-1.5x overall. This is limited by genuinely random data.
4. Codec tuning (O6): 1.1-1.5x alone. It overlaps 1-3, because a
   longer window finds the same repetition the models remove. After
   1-3 it adds an estimated 1.0-1.2x.
5. Record structure from the opcode (O1, which includes O4): 1.7x
   uncompressed [D on E mix], 1.1-1.5x compressed alone. It overlaps
   2 and 4, because constant tag, size and register bytes compress to
   nearly nothing under a codec or stream separation. After 1-4 it
   adds an estimated 1.0-1.1x.

Combined: 1.3-2.5x for M [E]. The upper bound is set by the
value-stream share, which B2 measures.

Evidence:
- STF stores:
  - an opcode per dynamic instruction (H5);
  - a 9 B target per taken branch, including direct branches (H2);
  - raw 64-bit addresses and values (misc/uatf_survey_stf.md 1.2,
    O3, O5);
  - all records in one LZ window (O2).
- Formats that avoid these costs:
  - SIFT: 1 B sequential records; code once per page.
  - drmemtrace: encoding once per PC per chunk; branch direction in
    the record type.
  - E-Trace/N-Trace: 0.2-0.5 bits/inst on kernels and 1.7-4.9 on OS
    windows for control flow [P].
- Counter-evidence:
  - ChampSim's <1 B/inst with xz for records that include load and
    store addresses [P] suggests strong codecs already capture much
    address redundancy. That lowers O3b against P_UATF-01.
  - No surveyed format publishes bits per data access or per value.
  - E-Trace's data trace is the only format that models data, and it
    has no published figures.

Risks:
- The share of value bytes may be high enough to cap the gain near
  1.3x.
- Modeling makes decoding sequential within a chunk and adds CPU work.
- The code table breaks on self-modifying code without invalidation.
- Predictors must be specified exactly.

### 17.3 File I/O

Read verdict: LIKELY.
- Library-level gain 3-10x [E], revised from 5-15x in P_UATF-01.
  Modeling adds per-access decode work, and no surveyed format
  publishes a read rate to anchor the top.
- Ranked techniques:
  1. A lean decoder into fixed or batched structs (O9, N9).
  2. Decode once per static instruction and use a successor pointer
     (N7). STF reads the opcode per dynamic instruction, and the
     performance model decodes it again.
  3. Fewer bytes to decompress, from the compression gains.
  4. Parallel decompression and deeper read-ahead (O8); this helps
     only after 1.
- Evidence:
  - drmemtrace: fixed 4096-entry buffer, one hash lookup per
    instruction, no per-record allocation (section 9.1).
  - SIFT: static decode cache (section 10.1).
  - STF: per-record object path (misc/uatf_survey_stf.md 6.2).
  - Counter-examples: gem5, TBM and CVP-1 read paths allocate per
    record or parse per field and are slower than STF [E].
- End to end, UPT time also includes the performance model's own cost
  per instruction, which is not documented.

Write verdict: POSSIBLE.
- Library CPU 2-5x [E], through:
  - direct appends without per-record dispatch (O10);
  - parallel compression (O7);
  - an asynchronous writer with a bounded queue (N6);
  - a fast codec at capture, recompressed later (N8);
  - writing the index once (O11) for traces of 1e9 or more
    instructions.
- End to end: 1.0-2x [E]. Spike's tracing slow path is paid whatever
  the format (section 1). O3 and O5 modeling add writer CPU.

### 17.4 Reconciliation with P_UATF-01 opportunities

```
Opp  P_UATF-01 claim              Now      Evidence (sections)
---- ---------------------------- -------- ------------------------------
O1   1.7x uncomp, 1.1-1.5x comp   confirm  SIFT/drmemtrace derive size
                                           and registers (10, 9); CVP
                                           class-gated fields (6)
O2   1.2-2x                       confirm  Parquet/Arrow practice (14);
                                           no trace format measures it
O3   addr 3-10x, insn 2-4x,       revise   split: O3a 2-6x insn stream
     M 1.5-3x                              (11, 12, 9, 10); O3b 1.2-2x
                                           addr stream (5, 11)
O4   2.0 B/inst, 1.05-1.2x        confirm  inside O1; CVP output-only
                                           values (6); 0 for SSTF
O5   1.2-2x value streams         revise   1.1-1.5x overall; E-Trace
                                           XOR/delta only (11)
O6   1.1-1.5x                     confirm  ChampSim xz <1 B/inst (5);
                                           drmemtrace zstd-3 2 MB (9)
O7   up to N x write              confirm  drmemtrace parallel raw2trace
                                           (9)
O8   read when decomp-bound       confirm  no counter-evidence
O9   5-15x read                   revise   3-10x with modeling (17.3)
O10  2-5x write CPU               confirm  Renode async writer (7)
O11  matters >= 1e9 inst          confirm  others write no index or a
                                           zip directory (9)
O12  seek snapshots               confirm  drmemtrace re-emits state;
                                           E/N-Trace sync reset (9, 11)
```

New opportunities (all [E]; none specifies a format):

```
New  Technique                            Source       Area
---- ------------------------------------ ------------ ----------------
N1   Encoding once per PC/page per chunk  DR, SIFT     size (in O3a)
N2   Mirrored predictors: return stack,   ET, NT       size (in O3a)
     branch predictor, jump cache, repeat
N3   Per-size delta, choose-smaller       ET data      size (O3b, O5)
     XOR/delta/full
N4   Delta bit-packing, byte transpose    Parquet      size (O2, O3b)
N5   Self-contained chunks re-emitting    DR           seek (O12)
     decode state
N6   Async writer, bounded block queue    Renode       write speed
N7   Decode once per static inst,         SIFT, DR     read speed
     successor pointer
N8   Fast capture codec, archive codec    DR           write speed
N9   Fixed-size batched decode buffers    DR, CS       read speed
N10  Length/size on records for skipping  SIFT, gem5   extensibility
     unknown types
```

Rejected as techniques for uatf [E]:
- Whole-file single-stream codecs (gem5, SIFT, Renode, CVP), because
  they remove seek.
- Per-field varint tags (protobuf, about 30% overhead in gem5).
- FlatBuffers with strings (TBM, about 140 B/inst).
- Text (Spike log, 44-90 B/inst).
- Lossy filtering (gem5 weight, drmemtrace L0 filters, SIFT spans).

## 18. Sources

Clones, all under the P_UATF-02 scratch directory, read only, not
built:
- ChampSim: https://github.com/ChampSim/ChampSim
  - master 5f0be14a12f81baec35583dd4721afa654e93981 (2026-11-13);
  - tag 2022-01 at 32a14451d4c706f9ef60263ef3f151c5ab70286c.
- CVP: https://github.com/eric-rotenberg/CVP
  - tag cvp1v6 d4cab874081139cf49a1862f59bd7610658bda55 (2019-12-25);
  - master 2e19be02ec3591cf2c5fef4947b4a3c772b5f9b1;
  - tag cvp2v2.2 6620860424c0874b70d23f543b1fe6e13b0f1e54.
- gem5: https://github.com/gem5/gem5 tag v25.1.0.1
  c8222cc67a399bfc01e8658dd14b30d5bfd634f9 (2026-04-21).
- protobuf: https://github.com/protocolbuffers/protobuf tag v21.12
  f0dc78d7e6e331b8c6bb2d5283e06aa26883ca7c (2022-12-12).
- Renode:
  - https://github.com/renode/renode-infrastructure
    55ef62e4e24221c0a1e14424eb00bd5486ef4682 (2026-11-30);
  - https://github.com/renode/renode
    0dee039b138c9bc1ebd5ee2b8438c2b4bac488ee (2026-11-30).
- TBM:
  - https://opensecura.googlesource.com/sim/tbm
    e856704c3e58fe7701913949cb085d38d3c883e0 (2023-05-23);
  - https://github.com/AmbiML/trace-based-model
    bad6a3e91f3d344758f7f16569b6cb3fb2e26dbd.
- DynamoRIO: https://github.com/DynamoRIO/dynamorio
  f3a099542b9b37f906981b151a3199866107c486 (2026-11-30).
- Sniper:
  - https://github.com/snipersim/snipersim
    7500506e593f316f751d52008679a0eefec534d7 (2026-11-02);
  - https://github.com/nus-comparch/riscv-isa-sim branch sift
    fa0c394bfa5e97ed19042bb7e57ae3a43fd6028c (2018-06-02).
- E-Trace: https://github.com/riscv-non-isa/riscv-trace-spec
  6e56740cebb9254b43963017cd5b2542819274e6 (2026-11-12; text = v2.1
  ffb6bb7).
- N-Trace: https://github.com/riscv-non-isa/tg-nexus-trace
  28f6ef9be6a41625f34d401695349cdb04e11e5f (2026-11-12; spec =
  1.0_Ratified f117773).
- Spike: https://github.com/riscv-software-src/riscv-isa-sim
  7df94dc089650d157b48cfb2f6bf935166fc6124 (2026-11-29).
- Parquet: https://github.com/apache/parquet-format
  5baa8669703fb887f8a0127678f66582800e25bc (2026-11-30).
- Arrow: https://github.com/apache/arrow
  bda07c4627d0008aaff4748bc56884bc406ff1e3 (2026-11-30).
- protobuf documentation:
  https://github.com/protocolbuffers/protocolbuffers.github.io
  7712b0c36f911534ef07b755900aa142efc39b9f (2026-11-19).
- STF spec: https://github.com/sparcians/stf_spec
  24e1403109fca1cc961af4c39bcb885c349b017a (2026-06-04, v1.7).

Local, read only:
- ext/stf_lib da90b0d410877d65849eb89332e392df67a5a2e9.
- ext/ua-spike, origin/vendor/condor-devel 23ac1a98: riscv/
  execute.cc, mmu.cc, csrs.cc and vector_unit.cc (cited
  `condor:<path>`). Default branch HEAD ca279a66.

Web, accessed 2026-11-30:
- https://www.microarch.org/cvp1/ and slides/cvp_intro.pdf
  (2018-06-03).
- https://dpc3.compas.cs.stonybrook.edu/champsim-traces/speccpu/
  (HTTP HEAD for sizes only; no traces downloaded).
- https://www.gem5.org/documentation/general_docs/cpu_models/TraceCPU
- https://arxiv.org/abs/2007.03152 (v2).
- https://zlib.net/manual.html
- https://protobuf.dev/programming-guides/encoding/
- antmicro.com blog posts of 2022-09-29 and 2023-07-18.
- renode.readthedocs.io execution tracing page.
- https://carrv.github.io/2018/papers/CARRV_2018_paper_7.pdf
- https://heirman.net/papers/carlson2014nodeperformance.pdf
- http://snipersim.org/documents/sniper-manual.pdf (2013-11-13).
- https://arxiv.org/pdf/2608.18170 (v1, CTTE).
- https://arxiv.org/abs/2504.01972 (v1, abstract).
- https://arxiv.org/abs/1209.2137 (v7).

Number tags: [P], [D] and [E] as defined in section 1. A file:line
reference without a tag means [P]. Section 2 tables carry the tags of
the per-format sections they summarize.
