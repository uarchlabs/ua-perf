<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
# uatf Survey, Part 1: STF in Depth
```
 FILE:    uatf_survey_stf.md
 SOURCE:  P_UATF-01
 STATUS:  DRAFT
 UPDATED: 2026-11-30
 CONTACT: Jeff Nye
```

## Summary

Scope. What STF (stf_lib at da90b0d, 2026-09-28) stores, and how it
encodes, compresses, writes and reads it. How Condor's Spike-STF
(ua-spike branch origin/vendor/condor-devel at 23ac1a9) drives the
writer. A check of claims H1-H10. Where a new format could do better.
Everything here comes from reading source. Nothing was run, timed or
measured.

Format. An STF trace is a flat stream of tagged records. Each record has
a 1-byte descriptor followed by packed, host-endian, fixed-width fields.
Variable-length parts appear only in vector register data, event
content, page-walk PTE lists and strings. Per instruction the records are
optional PC target, register, memory and event records, followed by a
mandatory opcode record that ends the instruction. The PC is not stored;
the reader works it out from opcode sizes and PC-target records.

Compression. A .zstf file is split into chunks of 100,000 opcode
records. Each chunk is one zstd frame at level 3, with no other zstd
parameters set and no dictionary. An index at the end of the file gives
each chunk's file offset, start PC and uncompressed size. Compression
runs on one background thread with one chunk in flight. Decompression
runs on one background thread, one chunk ahead. Both start a new
std::async thread for every chunk. The writer rewrites the whole index
after every chunk, so index write volume grows with the square of the
chunk count.

Spike-STF content. Every traced instruction gets its opcode. A taken
branch or jump gets a 64-bit target record. Memory records are optional
and give one access/content pair per access, which is one pair per
vector element. Destination register records are optional; source
operands are never written. Traps get event records. Spike-STF never
writes VLEN, masks, physical addresses, page walks, privilege mode or
vector register data. CSR writes are recorded as integer registers
whose number is the CSR address. This includes vl and vtype (0xc20,
0xc21), written by vsetvl* and by a fault-only-first trim; without
register records they are absent. Vector register writes are recorded
as integer registers with value 0.

Sizes (derived, using the instruction mix assumed in section 2.3):
about 5.0 B/inst uncompressed for instructions only, 13.1 B/inst with
memory records, 21.8 B/inst with memory and register records, and about
39 B/inst for a full-operand STF trace (sources and destinations).

Hypotheses. Confirmed: H2, H5, H7, H9. Partly confirmed: H1, H3, H4,
H6, H8, H10. None is refuted outright. The main corrections:
- H6: writes are per record, not per field. Two virtual fwrite_ calls
  per scalar record.
- H8: read objects are recycled from a thread-local cache, and each
  record's fields come in through one virtual read.
- H3: Spike-STF writes 28 or 40 bytes for a load, not 64.
- H4: the redundancy is real in the STF format but does not exist in
  Spike-STF output.

Opportunity (estimated, to be measured by UATF-03/UATF-06). The largest
gains are on the read path. Building an STFInst costs per-record
virtual reads, a factory, an object cache and a record map; a decoder
built for the purpose could be 5-15x faster at the library level. On
size, about 42% of the Spike-STF memory+register bytes can be derived
from the opcode or are duplicates. Modeling addresses, branches and
values could make files about 2-5x smaller than zstd-3 STF.
End-to-end write gains depend on the writer's share of Spike run time,
which UATF-03 measures.

Notation. File references `stf-inc/...` and `lib/...` are relative to
`ext/stf_lib` at da90b0d. References `condor:<path>` mean
`git -C ext/ua-spike show origin/vendor/condor-devel:<path>` at
23ac1a98. Every number is tagged:
- [S]: from source, exact.
- [D]: derived, computed from source.
- [E]: estimated, reasoned but not measured.

## 1. Record inventory

### 1.1 Encoding rules

- Descriptor: one byte, the `encoded::Descriptor` (uint8_t),
  `stf-inc/stf_descriptor.hpp:28-70` [S]. It is written first by every
  record, `stf-inc/stf_object.hpp:386-389, 412-414` [S].
- Fields: all POD fields of a record are written as one
  `__attribute__((packed))` container, `stf-inc/stf_object.hpp:48-52`,
  `stf-inc/stf_packed_container.hpp:16`. There is no padding and no
  alignment, and the byte order is the host's [S].
- No length field. The reader must know every descriptor. An unknown
  descriptor throws, `stf-inc/stf_factory.hpp:43-45, 77-82` [S].
- Order within an instruction: ascending encoded descriptor, with listed
  exceptions, ending with the opcode record (`lib/stf_writer.cpp:184-195`)
  [S]. A memory access must be followed by its content
  (`lib/stf_writer.cpp:174-177`) [S].
- Marker records: INST_OPCODE16/32 call `markerRecordCallback()`,
  `stf-inc/stf_record_interfaces.hpp:299-303, 311-316` [S]. Chunking and
  seeking count markers, not instructions.

### 1.2 Records

Sizes include the 1-byte descriptor. "Req" means:
- R: required.
- O: optional.
- T: transaction traces only.

All line references are in `stf-inc/stf_record_types.hpp` unless
noted.

```
Code Record             Fields (bytes)              Size   When     Req
---- ------------------ --------------------------- ------ -------- ---
  1  IDENTIFIER         char[3] "STF"  (36-97)      4      header   R
  2  VERSION            major u32, minor u32        9      header   R
                        (107-170); current 1.6
                        (stf-inc/stf.hpp:26-28)
  3  COMMENT            len u32, chars (180-235)    5+n    header,  O(4)
                                                           anywhere
  4  ISA                u16 (253-278)               3      header   R
  5  INST_IEM           u16 (288-313)               3      header,  R
                                                           mid-trace
  6  TRACE_INFO         generator u8, ver u8 x3,    7+n    header   R
                        comment len u16 + chars
                        (2227-2476)
  7  TRACE_INFO_FEATURE u64 bitmask (2498-2626)     9      header   R
  8  PROCESS_ID_EXT     hw_thread u32, pid u32,     13     header,  O(4)
                        tid u32 (964-1038)                 per inst
  9  FORCE_PC           u64 (323-343)               9      header,  R
                                                           per inst
 10  VLEN_CONFIG        vlen u32 (352-400)          5      header   O(1)
 11  PROTOCOL_ID        u8 (409-455)                2      header   T
 12  CLOCK_ID           id u8, name len u16 +       4+n    header   T
                        chars (464-552)
 13  ISA_EXTENDED       len u32, chars (562-617)    5+n    header   O
 19  END_HEADER         (none) (636-647)            1      header   R
 31  INST_PC_TARGET     target u64 (1359-1379)      9      per inst O
 40  INST_REG           reg u16, meta u8, data u64; 12     per inst O(4)
                        vector: + (VLEN/64-1) x u64 12+8k
                        (1390-1774); meta = operand
                        type<<4 | reg type
                        (stf-inc/stf_reg_def.hpp:
                        34-45, 205-251)
 41  INST_READY_REG     reg u16 (2076-2101)         3      per inst O
 50  PAGE_TABLE_WALK    va u64, index u64, page     22+16p per event O
                        size u32, count u8,
                        p x (pa u64, pte u64)
                        (656-928)
 60  INST_MEM_ACCESS    addr u64, size u16, attr    14     per acc  O(4)
                        u16, type u8 (1819-1934)
 61  INST_MEM_CONTENT   data u64 (1784-1809)        9      per acc  O(2)
 62  BUS_MASTER_ACCESS  addr u64, size u16, src u8, 18     per acc  O
                        src idx u8, attr u32, type
                        u8 (2111-2182)
 63  BUS_MASTER_CONTENT data u64 (2192-2217)        9      per acc  O
100  EVENT              event u32 or u64(3), count  6+8c   per     O
                        u8, c x u64 (1048-1307)     10+8c  event
101  EVENT_PC_TARGET    target u64 (1329-1349)      9      per     O
                                                           event
230  INST_MICROOP       size u8, uop u32            6      per inst O
                        (2004-2066)
240  INST_OPCODE32      u32 (1944-1964)             5      per inst R
241  INST_OPCODE16      u16 (1974-1994)             3      per inst R
250  TRANSACTION        id u64, cycle delta u64,    20+    per txn  T
                        clock u8, metadata count
                        u16, metadata, protocol
                        data (2649-3219)
251  TRANSACTION_DEP    id u64, cycle delta u64,    18     per txn  T
                        clock u8 (3227-3330)
```

Notes on the table:
- (1) VLEN_CONFIG is required before any vector INST_REG record;
  writing one without it asserts (1667-1669, 1694-1696) [S].
- (2) INST_MEM_CONTENT is required after every INST_MEM_ACCESS
  (`lib/stf_writer.cpp:174-177`) [S]. So STF cannot carry an address
  without data.
- (3) EVENT is 32-bit unless the TRACE_INFO_FEATURE bit
  STF_CONTAIN_EVENT64 is set (2500-2503, 1228-1234). STFWriter sets the
  bit for RV64 (`lib/stf_writer.cpp:131-133`) [S].
- (4) The published STF spec (stf_spec v1.7) marks COMMENT,
  PROCESS_ID_EXT, INST_REG and INST_MEM_ACCESS mandatory. stf_lib treats
  them as optional: neither the reader nor the writer requires them.
  See misc/uatf_survey.md section 16.
- R for ISA, INST_IEM and FORCE_PC: the reader asserts all three are in
  the header (`lib/stf_reader.cpp:17-20`) [S].
- TRANSACTION size: 1 + 8 + 8 + 1 + 2 = 20 B with no metadata, plus
  metadata elements and protocol data (3066-3072, 2848, 2855;
  `stf-inc/stf_clock_id.hpp:17`) [S].
- One instruction is one opcode record, either 5 or 3 bytes [S]. The
  instruction encoding is stored for every dynamic instruction.
  The PC is never stored. PCTracker computes it as the previous PC plus
  the opcode size, or as the last PC-target or FORCE_PC value
  (`stf-inc/stf_pc_tracker.hpp:90-110`, `lib/stf_pc_tracker.cpp:5-7`)
  [S].
- Header order, as enforced by STFWriter::flushHeader: IDENTIFIER,
  VERSION, COMMENT*, ISA, IEM, TRACE_INFO+, TRACE_INFO_FEATURE,
  PROCESS_ID_EXT?, FORCE_PC, VLEN_CONFIG?, ISA_EXTENDED?, END_HEADER
  (`lib/stf_writer.cpp:39-146`, `lib/stf_writer_base.cpp:72-73,
  139-143`) [S]. The reader requires IDENTIFIER, then VERSION, then at
  least one TRACE_INFO and one TRACE_INFO_FEATURE, and ISA, IEM and
  FORCE_PC in the header (`lib/stf_reader.cpp:17-20, 25-95`,
  `lib/stf_reader_base.cpp:12-16`) [S].
- Page tables: PAGE_TABLE_WALK records can be embedded (feature
  STF_CONTAIN_PTE). The reader can also open a separate PTE file
  (`stf-inc/stf_inst_reader.hpp:427-439`) [S].

### 1.3 Container (.zstf)

Layout [S], from `stf-inc/stf_compressed_ofstream.hpp:181-221,
313-341`, `stf-inc/stf_compressed_chunked_base.hpp:26-31` and
`stf-inc/zstd/stf_zstd_interface.hpp:15`:
- "ZSTF" magic, 4 bytes.
- Chunk size in markers, a size_t, 8 bytes.
- File offset of the end of the last chunk, an off_t, 8 bytes.
- The chunks, one zstd frame each.
- The index: a count (size_t), then one entry per chunk of offset
  (off_t), start PC (u64) and uncompressed size (size_t), 24 bytes per
  entry.

All fields are host-endian and host-width. The header records (section
1.2) are the first bytes of chunk 0. Other file types: plain .stf;
.stf.gz and .stf.xz through popen of gzip or xz; .sh as a generator
script (`lib/stf_writer_base.cpp:30-67`, `lib/stf_reader_base.cpp:
28-55`) [S].

### 1.4 Transaction (protocol) traces

There is a second trace kind for bus and protocol transactions. Header:
PROTOCOL_ID (TileLink or channel) and CLOCK_ID. Body: TRANSACTION
records, each with an id, a cycle delta, a clock id, typed metadata and
a protocol payload, plus TRANSACTION_DEPENDENCY records. It has its own
writer and reader (`stf-inc/stf_transaction_writer.hpp:19`,
`stf-inc/stf_transaction_reader.hpp:15`) [S]. STFWriter refuses these
records in an instruction trace (`lib/stf_writer.cpp:231-235`) [S]. The
transaction kind is not relevant to uatf v1 and is not analyzed
further.

## 2. Content against the criteria

There are two columns below:
- "STF format": what stf_lib can represent.
- "Spike-STF": what Condor's tracer actually writes (section 4).

### 2.1 Content

```
Item              STF format                  Spike-STF
----------------- --------------------------- ---------------------------
PC                implied (PCTracker);        implied; FORCE_PC after
                  FORCE_PC at discontinuity   untraced gap
                                              (stf_tracer.h:376-379)
Encoding          opcode every instruction    yes, every instruction
                  (16/32-bit)                 (stf_tracer.h:401-405)
Register numbers  INST_REG, int/fp/vec/csr    dest only; fp correct;
and values        types, STATE/SOURCE/DEST,   CSR and vector mislabeled
                  scalar 64-bit, vector full  as INTEGER; vector value 0
                  VLEN                        (stf_tracer.h:676-688)
Memory address    INST_MEM_ACCESS, 64-bit,    VA from Spike commit log,
                  one address                 per access/element
                                              (stf_tracer.h:649-669)
Memory size       u16 bytes                   from log (1-8)
Memory data       u64 per access record;      loads masked to size,
                  accesses > 8 B need several stores unmasked; each
                  records                     log entry <= 8 B
                                              (condor:riscv/mmu.cc:
                                              331, 420-426)
Exceptions,       EVENT (RISC-V cause codes,  EVENT with cause, content
interrupts        content words) +            {0} placeholder, then
                  EVENT_PC_TARGET             EVENT_PC_TARGET = handler
                  (stf_record_types.hpp:      (stf_tracer.h:433-476);
                  1061-1116)                  interrupt adds a fake
                                              opcode16 0x0000
                                              (stf_tracer.h:480-492)
CSR side effects  as CSR INST_REG records     every csr_t::write that
                  (STF_REG_TYPE::CSR)         Spike logs, as INTEGER
                                              reg number = CSR address
                                              (condor:riscv/csrs.cc:
                                              55-69); vl/vtype through
                                              vector_csr_t::write_raw,
                                              which also logs
                                              (csrs.cc:1593-1597)
```

### 2.2 RVA23 content

```
Item              STF format                  Spike-STF
----------------- --------------------------- ---------------------------
Vector element    one MEM_ACCESS+CONTENT per  one pair per active
addresses         access, any number per      element and per segment
(unit, strided,   instruction; no element     field; no element index,
indexed, segment) index or field number       field, EEW or stride
                                              (condor:riscv/
                                              v_ext_macros.h:1250-1348)
Masks             only as v0 source INST_REG  not written; masked-off
                  (full VLEN)                 elements simply absent
Fault-only-first  no dedicated record; new   with R, the trimmed vl as
                  vl as CSR INST_REG          INTEGER reg 0xc20, logged
                                              like vl below (condor:
                                              riscv/v_ext_macros.h:
                                              1387); without R, only
                                              fewer element accesses
vl / vtype        CSR INST_REG (STF_REG_CSR_  with R, INTEGER reg records
                  VL/VTYPE, stf_reg_def.hpp:  0xc20/0xc21: set_vl writes
                  834-836); STFInst marks     them with write_raw, which
                  vector by vl+vstart         logs for vector_csr_t
                  operands (stf_inst.hpp:     (condor:riscv/
                  1384-1386)                  vector_unit.cc:20-21,
                                              75-89; csrs.cc:67-70,
                                              1593-1597); vtype only
                                              when it changes (:32);
                                              without R, absent
VLEN              VLEN_CONFIG header record   not written ("TODO",
                                              stf_tracer.h:778)
Vector reg data   full VLEN per record        value 0, typed INTEGER
                                              (condor:riscv/
                                              vector_unit.cc:95-97)
Virtual / phys    one address per access;     VA only; the feature bit
address           PAs only via PAGE_TABLE_    STF_CONTAIN_PHYSICAL_
                  WALK / PTE file; single-    ADDRESS is set anyway
                  stage walk only             (stf_tracer.h:780-782)
Privilege mode    MODE_CHANGE event with      not written; only a trace
                  U/S/H/M (stf_enums.hpp:     filter (stf_tracer.h:
                  149-154); no V bit, so no   358, 823-848)
                  VS/VU vs HS/U distinction
Trap entry        EVENT + EVENT_PC_TARGET     yes (cause, handler PC);
                                              tval/epc not in content
Trap resume       xRET is a taken PC target   yes, via taken-branch flag
                                              on set_pc_and_serialize
                                              (condor:riscv/
                                              decode_macros.h:242-254)
Extension set     ISA_EXTENDED string         not written
```

### 2.3 Size (bytes per instruction)

Per-class costs are in section 3. For an average I assume a mix [E],
typical of compiled RV64GC integer code:
- ALU/other 48%, loads 25%, stores 10%.
- Conditional branches 13%, of which 55% are taken.
- Jumps 4%, half of them writing a link register.
- 50% of dynamic instructions are 16-bit.
- Destination writes 0.73 per instruction; sources 1.45 per
  instruction.

Spike-STF modes (section 4):
- base: no memory or register options.
- M: `--stf_trace_memory_records`.
- R: `--stf_trace_register_state`.

Bytes per instruction [D], each the sum of record terms over the mix:
- base: opcode 4.0 + PC target 1.0 = 5.0.
- M: base + memory 8.05 = 13.1.
- R: base + destination registers 8.76 = 13.8.
- M+R: 21.8.
- Full-operand STF, not Spike-STF: M+R + sources 17.4 = about 39.

Compressed sizes [E]: about 0.3-1 B/inst for base, 3-6 for M and 4-8
for M+R at zstd-3. These rest on general zstd behavior: tight loops
compress very well, while addresses and data compress poorly. UATF-03
measures them.

"Without values": STF cannot carry addresses without data (note 2 in
section 1.2). The only value-free STF trace is base, at 5.0 B/inst
[D].

### 2.4 Speed

Write and read paths are traced in section 6. Summary [D]:
- Write. Four virtual dispatches and two buffer appends per scalar
  record. Compression is zstd-3 on one thread.
- Read. Per record: two virtual reads, an indirect constructor call, an
  object-cache pop and push, and two container appends. Decompression
  runs one chunk ahead on one thread.

### 2.5 Compression method and settings

zstd, default level 3, in chunks of 100,000 markers, one frame per
chunk, no dictionary and no other parameters. gzip and xz are available
only through external processes. Details are in section 5.

### 2.6 Random access and region seek

- The .zstf index locates the chunk; the reader then walks records
  inside the chunk (section 5.5).
- Plain .stf has no index; seek walks records from the current point
  (`lib/stf_ifstream.cpp:6-18`) [S].
- .gz/.xz streams cannot seek.
- STFIndexer builds an in-memory index every 1024 markers by scanning
  the whole trace with a second reader on a background thread
  (`stf-inc/stf_indexer.hpp:21-80`) [S]. The index is not saved.
- Only the PC is restored at a chunk start (start PC in the index).
  Register state, vl/vtype and privilege are not.

### 2.7 Wrong-path support

None. No descriptor marks a squashed or wrong-path instruction
(`stf-inc/stf_descriptor.hpp:28-70`) [S], and every opcode record is
taken as a retired instruction. Adding it would need a new descriptor
and a library change, because readers reject unknown descriptors.

### 2.8 Multi-hart support and per-hart ordering

- PROCESS_ID_EXT (hw_thread_id, pid, tid) can be written before any
  instruction, and STFInstReader applies it to the instructions that
  follow (`stf-inc/stf_inst_reader.hpp:238-245`) [S].
- Feature bits STF_CONTAIN_MULTI_THREAD and _MULTI_CORE exist
  (`stf-inc/stf_enums.hpp:136-137`) [S].
- All harts share one stream, and the only ordering is file order.
  There are no per-hart chunks or indices.
- Spike-STF refuses more than one CPU (`condor:riscv/stf_tracer.h:
  868-871`) [S].

### 2.9 Versioning and extensibility

- VERSION 1.6, oldest supported 1.2, checked by checkVersion
  (`stf-inc/stf.hpp:26-60`) [S].
- Feature bitmask u64 (`stf-inc/stf_enums.hpp:117-142`) [S].
- Free text in COMMENT and ISA_EXTENDED.
- Records have no length field. Adding a record type breaks every
  older reader, and old readers cannot skip unknown records.
- The container is host-endian and host-width (section 1.3).

### 2.10 Tooling

- stf_lib (C++20, `CMakeLists.txt:19`).
- stfpy, Cython bindings for the instruction reader
  (`stfpy/setup.py:4, 27`).
- stf_tools (stf_dump and others), a separate repo, which
  `condor:scripts/run-spike-stf.sh:43` expects at ../stf_tools.
- STFIndexer and the PTE reader.
- Unit tests are a stub (README.md, "just a stub").
- The specification is published at github.com/sparcians/stf_spec
  (README.md:8; not consulted for this task).

### 2.11 License

- stf_lib: Apache-2.0 (`LICENSE:1-2`) [S].
- Condor Spike-STF files: Apache-2.0
  (`condor:riscv/stf_tracer.h:5-15`) [S].

## 3. Uncompressed byte cost per instruction class

Record sizes from section 1.2 [S]:

```
OP32 5   OP16 3   PCT 9   REG 12   MA 14   MC 9   EV 18   EVPCT 9
```

EV is 18 because Spike-STF writes RV64 traces with EVENT64 set and
exactly one content word: 1 + 8 + 1 + 8.

Columns: base, M, R and M+R as defined in section 2.3. Sums are
record-by-record [D].

```
Class / example          Records (in write order)         base  M   R  M+R
------------------------ -------------------------------- ---- --- --- ---
Integer ALU              [REG dst] + OP32                   5    5  17  17
  add a4,a2,a1           12 + 5
Load                     [REG dst] + [MA+MC] + OP32         5   28  17  40
  ld a0,8(a1)            12 + 14 + 9 + 5
Store                    [MA+MC] + OP32                     5   28   5  28
  sd a0,8(a1)            14 + 9 + 5
Cond. branch, taken      PCT + OP32                        14   14  14  14
  beq a0,a1,L            9 + 5
Cond. branch, not taken  OP32                               5    5   5   5
Indirect jump            PCT + [REG dst] + OP32            14   14  26  26
  jalr ra,0(a5)          9 + 12 + 5
Compressed               [REG dst] + OP16                   3    3  15  15
  c.addi a0,1            12 + 3
  c.lw a0,0(a1)          [REG] + [MA+MC] + OP16             3   26  15  38
CSR access               [REG rd] + [REG csr] + OP32        5    5  29  29
  csrrw a0,sscratch,a1   12 + 12 + 5; csr typed INTEGER
  csrr a0,cycle          [REG rd] + OP32                    5    5  17  17
Trap (ecall, U to S)     PCT + [REG csr x6] + EV + EVPCT   41   41 113 113
                         + OP32
                         9 + 72 + 18 + 9 + 5
Interrupt                PCT + [REG csr x6] + EV + EVPCT   39   39 111 111
                         + OP16(0x0000)
Unit-stride vector load  [REG vd] + n x (MA+MC) + OP32      5  189  17 201
  vle32.v v8,(a0)        12 + 8 x 23 + 5
Strided vector load      as unit-stride                     5  189  17 201
  vlse32.v v8,(a0),a1
Indexed vector load      as unit-stride                     5  189  17 201
  vluxei32.v v8,(a0),v4
Segment vector load      [REG vd x4] + n*nf x (MA+MC)       5  741  53 789
  vlseg4e32.v v8,(a0)    + OP32: 48 + 32 x 23 + 5
```

Assumptions and notes for the table:
- Vector rows use VLEN 256, SEW 32, LMUL 1, vl 8 and no mask [E]. The
  general cost is 5 + 23 x (active elements x fields) bytes, plus
  12 x (vector registers written) with R.
- Masked-off elements emit nothing. Stride, index values, the mask and
  vl are not recorded. This is why strided and indexed loads cost the
  same as unit-stride.
- The vector register record is the mislabeled INTEGER record with
  value 0 (section 4.3).
- The trap row assumes the six CSR writes Spike makes when taking an
  S-mode trap: scause, sepc, stval, htval, htinst, sstatus
  (`condor:riscv/processor.cc:687-701`) [S]. An M-mode trap also makes
  six: mepc, mcause, mtval, mtval2, mtinst, mstatus (`:733-745`).
- The interrupt row assumes the same CSR records; whether the commit
  log is reset before an interrupt was not verified.
- For comparison, the STF format can carry the destination vector
  register at its real width, 12 + 8 x 3 = 36 B at VLEN 256
  (`stf_record_types.hpp:1659-1679`) [D]. Spike-STF does not.
- A full-operand STF writer would add 12 B per source register: +24 for
  the ALU example, +12 for a load, +24 for a store [D].

## 4. How Spike-STF uses the writer

All references are to `condor:riscv/stf_tracer.h` unless noted.

### 4.1 Setup

- open_trace (738-786) opens the writer with the default compression
  level and chunk size (740), so .zstf means zstd-3 in 100k chunks.
- It writes TRACE_INFO (generator SPIKE, version and SHA string), a
  comment holding the stf_lib SHA, ISA RISCV, IEM RV64 with feature
  STF_CONTAIN_RV64, feature STF_CONTAIN_PHYSICAL_ADDRESS, and FORCE_PC.
- STFWriter adds EVENT64 (`lib/stf_writer.cpp:131-133`).
- No VLEN_CONFIG (778, "TODO") and no ISA_EXTENDED.
- At each region start, record_machine_state (693-734) writes 32 x
  REG_STATE records and, if FLEN <= 64, another 32 FP REG_STATE
  records, but only with R: 768 B [D]. Vector state is not dumped
  (730-732).

### 4.2 Per instruction (trace_element, 346-412)

1. FORCE_PC if the previous instruction was not traced (376-379).
2. INST_PC_TARGET with the next PC if Spike's taken-branch flag is set.
   The flag is set by set_pc and set_pc_and_serialize: branches,
   jumps, xRET (`condor:riscv/decode_macros.h:242-254`) (381-383).
3. With R: emit_register_records (393-395, 676-688), one REG_DEST
   record per entry in Spike's commit-log register map.
4. With M: emit_memory_records (397-399, 649-669). Each logged read is
   MA(addr, size, attr 0, READ) + MC(value masked to size); each logged
   write is MA(..., WRITE) + MC(value).
5. INST_OPCODE32, or INST_OPCODE16 of the low 16 bits (401-405).

### 4.3 What it adds or gets wrong beyond stf_lib

- No source operands are ever written. Register records exist only for
  destinations (683-686).
- emit_register_records types a register as FLOATING_POINT if bit 0 of
  the log key is set, and INTEGER otherwise (681-682). Spike's keys are
  (reg<<4)|type, with type 0 = x, 1 = f, 2 = v, 3 = vstatus, 4 = CSR
  (`condor:riscv/decode_macros.h:36-44`, `csrs.cc:69`,
  `vector_unit.cc:97`). So:
  - CSR writes become INTEGER registers numbered by the CSR address.
    This includes vl and vtype (0xc20, 0xc21), written by vsetvl* and
    by a fault-only-first trim through vector_csr_t::write_raw, which
    logs (`csrs.cc:1593-1597`, `vector_unit.cc:75-89`,
    `v_ext_macros.h:1387`).
  - Vector writes become INTEGER registers with value 0.
  - The vstatus marker becomes f0 = 0.
  All of these values are 64-bit `r.second.v[0]` only.
- Memory records come from Spike's commit log. There is one entry per
  scalar access and one per vector element and segment field. A
  page-crossing scalar store is logged in pieces of at most 8 bytes
  (`condor:riscv/mmu.cc:420-426`).
- Traps (trace_event, 417-520) write PCT(handler), registers, memory,
  EVENT(cause, {0}) and EVENT_PC_TARGET(handler), then trace the
  instruction. For an interrupt, fetch fault or illegal instruction, the
  "instruction" is the fake encoding 0 (480-492), which is written as
  INST_OPCODE16 0x0000.
- No MODE_CHANGE events are written. Privilege is used only to filter
  which instructions are traced (358, 438-448).
- Options (`condor:riscv/stf_handler.h:297-400`): trace file;
  macro-delimited or count-delimited regions; start and count;
  privilege-mode filter; process PPN filter; memory records; register
  state; stop-on-macro; include macros; zero SHAs; stats file.
  `run-spike-stf.sh:33-38` uses macro tracing with memory records
  only, which is mode M.

## 5. Compression

### 5.1 Chunking

- A chunk holds DEFAULT_CHUNK_SIZE = 100,000 marker records
  (`stf-inc/stf_compressed_chunked_base.hpp:19`) [S]. The size is
  configurable at open (`stf-inc/stf_writer.hpp:67-69`) and stored in
  the file header.
- A chunk can only end at a marker, so an instruction never spans two
  chunks (`stf-inc/stf_compressed_ofstream.hpp:136-151, 343-352`) [S].
- At 13-22 B/inst the uncompressed chunk is 1.3-2.2 MB [D]. It is held
  in memory whole, in a buffer that doubles as it grows
  (`stf-inc/stf_compression_buffer.hpp:333-350`) [S].

### 5.2 zstd settings

- Level: ZSTD_CLEVEL_DEFAULT = 3
  (`stf-inc/zstd/stf_zstd_compressor.hpp:11-13, 29`) [S]. The system
  zstd.h is v1.4.8 and defines it as 3 at line 95 [S]; the build in
  ext/stf_lib/release links it (release/CMakeCache.txt:295).
- The level is the only parameter set (`:43`) [S]. There is no
  windowLog, no long-distance matching, no strategy, no nbWorkers
  (compression is single-threaded inside zstd), no dictionary and no
  checksum.
- Each chunk is one ZSTD_compressStream2(continue) call over the whole
  chunk, then ZSTD_endStream, then ZSTD_CCtx_reset(session_only)
  (`:63-86, 107-131`) [S]. Every chunk is therefore an independent
  frame, and the match window never crosses a chunk boundary.
- Decompression is one ZSTD_decompressStream into a buffer sized to the
  recorded uncompressed size, then a reset
  (`stf-inc/zstd/stf_zstd_decompressor.hpp:42-65`,
  `stf-inc/stf_compressed_ifstream_base.hpp:185-214`) [S].

### 5.3 Threading

- Writer: each full chunk is handed to a new std::async(launch::async)
  task. Before launching it, the writer waits for the previous task, so
  at most one chunk is being compressed while the producer fills the
  next (`stf-inc/stf_compressed_ofstream.hpp:136-151`) [S].
- The background task compresses, writes the frame, rewrites the index,
  patches the header with two fseeks, and masks and unmasks signals
  (`:129-134, 181-221`) [S].
- Reader: one async decompression of the next chunk, started at each
  chunk boundary and awaited at the next
  (`stf-inc/stf_compressed_ifstream.hpp:60-101, 149-162`) [S]. The
  file read of the compressed chunk also happens on that thread.
- A single-threaded reader is chosen by the STF_SINGLE_THREADED
  environment variable or a constructor flag
  (`lib/stf_reader_base.cpp:33-38`) [S].

### 5.4 Index

- After every chunk, the writer appends the whole index after the new
  frame and patches the header pointer
  (`stf-inc/stf_compressed_ofstream.hpp:200-220`) [S]. The next frame
  overwrites that index.
- Index bytes written over a run: the sum for k = 1..n of
  (8 + 24k), about 12 n^2 bytes, written as 3 fwrite calls per entry
  (`:71-75, 95-101`) [D]:
  - 1e8 instructions (1,000 chunks): about 12 MB and 1.5e6 calls.
  - 1e9 instructions (10,000 chunks): about 1.2 GB and 1.5e8 calls.
  - 1e10 instructions: about 120 GB.
- Most of these rewrites land in the page cache over the same pages,
  so disk traffic is lower [E]. The CPU cost runs on the compression
  thread.
- The benefit is that the file is readable after every chunk, which
  helps when a run is killed (signals are masked during the update).

### 5.5 How a reader seeks

- seek(n) computes the chunk from the marker count. Within the current
  chunk, it walks records (`stf-inc/stf_compressed_ifstream_base.hpp:
  466-482`) [S].
- Otherwise it cancels in-flight work, fseeks to the chunk offset, sets
  the PC from the index start PC, decompresses the chunk synchronously,
  and walks the remaining markers record by record through the full
  object path (`:377-398`, `lib/stf_ifstream.cpp:6-18`) [S].
- Worst-case seek cost: one chunk decompression plus up to 100k
  instructions of record decoding [D].
- Header state (VLEN, event width, ISA) comes from chunk 0, which is
  parsed at open.

## 6. Write and read paths

### 6.1 Write, per record (STFWriter to .zstf)

1. The caller builds a temporary record on the stack. It has a vptr.
   INST_REG holds a boost small_vector with inline capacity 1, so there
   is no heap allocation (`stf_record_types.hpp:1402-1407`) [S].
2. `STFWriter::operator<<` (`lib/stf_writer.cpp:163-253`) runs the
   descriptor conversion, the ordering stf_assert (about 10 compares),
   a switch of header-state asserts, and state updates [S]. stf_assert
   is always compiled in (`stf-inc/stf_exception.hpp:253-267`) [S].
   STFWriter is final and Spike holds it by value
   (`condor:riscv/stf_tracer.h:925`), so this call can be devirtualized
   [E].
3. `*stream_ << rec`: a virtual call through
   `STFOFstream::operator<<(const STFBaseObject&)`
   (`stf-inc/stf_writer_base.hpp:211-212`, `stf-inc/stf_ofstream.hpp:183`,
   `lib/stf_ofstream.cpp:10-13`) [S].
4. `rec.pack()`: a virtual call (`stf-inc/stf_object.hpp:209, 386-389`)
   [S].
5. writeTraceId: writeFromPtr_ asserts the stream, makes a virtual
   fwrite_ call, and asserts the count. The compressed fwrite_ checks
   the buffer fits (and grows it if not), std::copy's the bytes, and
   sets two flags (`stf-inc/stf_ofstream.hpp:32-47`,
   `stf-inc/stf_compressed_ofstream.hpp:118-127`) [S].
6. pack_impl: one packed body, through the same writeFromPtr_ and
   fwrite_ path. A vector INST_REG adds one more fwrite_ for its tail;
   EVENT needs 3 fwrite_ for its body; strings need 2.
7. Opcode records only: PC tracking plus a virtual markerRecordCallback
   with the chunk-boundary check
   (`stf-inc/stf_record_interfaces.hpp:299-303`) [S].

Counts [D]:
- A scalar record makes 4 virtual dispatches and 2 fwrite_ copies of
  1-13 bytes each.
- A Spike-STF M+R load (4 records): 17 dispatches and 8 fwrite_.
- The H3 load (6 records): 25 dispatches and 12 fwrite_.
- There are no per-record heap allocations.

Dominant costs [E]:
- Per-record fixed overhead (dispatch, asserts, ordering checks) is
  comparable to or larger than the bytes copied, because records are
  3-14 bytes. Writer CPU therefore scales with record count.
- zstd-3 runs on the background thread. With one chunk in flight, the
  producer waits whenever compressing chunk k takes longer than
  producing chunk k+1.

### 6.2 Read, per record (STFInstReader on .zstf)

1. The ring of 1024 STFInst refills 512 at a time
   (`stf-inc/stf_buffered_reader.hpp:55, 267-295, 339-376`) [S].
2. Each slot is reset before it is refilled
   (`stf-inc/stf_inst.hpp:1331-1366`). The reset clears events,
   operand and memory vectors, and the RecordMap. Clearing the
   RecordMap returns every record in the slot to the thread-local
   object cache through a custom deleter
   (`stf-inc/stf_pool.hpp:317-325`) [S].
3. readRecord_ (`stf_buffered_reader.hpp:403-412`) calls
   `STFIFstream::operator>>(unique_ptr)`, which has a try/catch
   (`stf-inc/stf_ifstream.hpp:372-386`), then
   Factory::construct (`stf-inc/stf_factory.hpp:143-147`). Factory
   construction does the following:
   - It reads the descriptor through the virtual fread_u8_. That call
     checks for end of input, copies 1 byte and advances
     (`stf-inc/stf_compressed_ifstream_base.hpp:254-276`) [S].
   - getConstructor_ is out of line (`stf-inc/stf_factory.hpp:
     187-191`), followed by an indirect call through the constructor
     table (`:73`) [S].
   - STFPool::construct_ pops a recycled object from the thread-local
     per-type cache (up to 3072 objects per type) and calls
     unpack_impl on it. Only when the cache is empty does it allocate
     from a boost fast_pool_allocator (`stf-inc/stf_pool.hpp:169,
     244, 279-298`) [S].
   - unpack_impl makes one virtual freadPackedContainer_ call, which
     points a view at the decompressed buffer with no copy
     (`stf-inc/stf_compressed_ifstream_base.hpp:343-354`). The fields
     are then copied out inline with an assert
     (`stf-inc/stf_packed_container.hpp:166-170`) [S].
4. A filter check, then the record is filed in the RecordMap: an array
   indexed by descriptor of small_vectors of unique_ptr
   (`stf-inc/stf_record_map.hpp:466-468, 685-688`) [S].
5. A descriptor test (`stf-inc/stf_inst_reader.hpp:150-293`) files the
   record a second time, into the typed operand, memory or event
   vectors (`stf-inc/stf_inst.hpp:1394-1404`) [S].
6. The opcode record finalizes the STFInst and makes a virtual
   markerRecordCallback. At a chunk boundary that waits for the next
   decompressed chunk and starts a new async thread
   (`stf-inc/stf_compressed_ifstream.hpp:149-162`) [S].

Counts [D]:
- Per record: 2 virtual reads, 1 out-of-line call, 1 indirect call, 2
  thread-local cache operations (pop now, push at reset), 2 container
  appends, and a unique_ptr with a deleter.
- Per instruction: a reset, a finalize and 1 virtual callback.

Dominant cost [E]: the per-record object path on the consumer thread.
Decompression overlaps with it on the other thread. At zstd decode
speeds of order 1 GB/s and 13-22 B/inst, decompression is not the
first bottleneck.

Plain .stf: each virtual fread_* goes to libc fread on a locked FILE*
(`stf-inc/stf_ifstream.hpp:38-118`) [S]. The raw STFReader skips
STFInst assembly but keeps steps 3 and 4.

## 7. Hypotheses

**H1. Partly confirmed.**
- Confirmed:
  - Separate records with a 1-byte tag (`stf-inc/stf_descriptor.hpp:
    28-30`, `stf-inc/stf_object.hpp:412-414`).
  - zstd level 3 (`stf-inc/zstd/stf_zstd_compressor.hpp:29`).
  - Independent chunks of 100,000 (`stf-inc/stf_compressed_chunked_
    base.hpp:19`; resets at `stf_zstd_compressor.hpp:123` and
    `stf_zstd_decompressor.hpp:64`).
- Corrections:
  - Fields are fixed-width except vector data, event content, PTE lists
    and strings.
  - The chunk unit is marker records, not instructions. Spike-STF's
    fake interrupt opcode counts as one.
  - The level and chunk size are parameters
    (`lib/stf_writer_base.cpp:33-37`); Spike-STF uses the defaults.

**H2. Confirmed.** Every figure matches [S]:
- Opcode 5/3 bytes, PC implied.
- Register 12 bytes.
- Memory access 14 bytes.
- Memory content 9 bytes, always 8 data bytes.
- Branch target 9 bytes.

Corrections to the field breakdown:
- The register record's "operand type" byte holds both the operand type
  and the register type (`stf-inc/stf_reg_def.hpp:249-251`).
- Vector registers carry the full VLEN: 12 + 8 x (VLEN/64 - 1)
  (`stf_record_types.hpp:1667-1678`).
- The branch target is stored even for direct branches, whose target
  follows from the PC and the opcode.

**H3. Partly confirmed.**
- The arithmetic holds [D]: 3 x 12 + 14 + 9 + 5 = 64.
- An RV64 scalar load has one source register, giving 52 B [D].
- Spike-STF writes 28 B (M) or 40 B (M+R), because it never writes
  sources (section 3).

**H4. Partly confirmed.**
- In the STF format, source values repeat earlier destination values,
  given a REG_STATE dump and complete destination logging. At an
  assumed 1.45 sources and 0.73 destinations per instruction, sources
  are about 66% of register bytes [E].
- Spike-STF writes no source records
  (`condor:riscv/stf_tracer.h:676-688`), so for Spike-STF traces the
  saving is zero.
- Its destination log is also incomplete: vector values are 0, and
  CSRs, including vl/vtype (logged only with R), are mislabeled
  INTEGER. A reader could not rebuild source values from it.

**H5. Confirmed.**
- An opcode record is written for every dynamic instruction
  (`condor:riscv/stf_tracer.h:401-405`).
- The format has no static code table and no deduplication.
- The PC is implied (`stf-inc/stf_pc_tracker.hpp:100-110`).

**H6. Partly confirmed.**
- Confirmed: every write is a virtual fwrite_ with a fit (bounds
  check and growth) and a copy (`stf-inc/stf_compressed_ofstream.hpp:
  118-127`).
- Correction: it is per record, not per field. All POD fields are
  packed into one write (`stf-inc/stf_object.hpp:48-52`).
- Corrected count for the H3 load: 12 fwrite_ calls and 25 virtual
  dispatches [D]. For a Spike-STF M+R load: 8 and 17 [D].

**H7. Confirmed.**
- One std::async task per chunk (a new thread), with at most one in
  flight (`stf-inc/stf_compressed_ofstream.hpp:136-151`).
- zstd itself runs single-threaded.
- The same thread also writes the frame and rewrites the whole index
  (`:181-221`).

**H8. Partly confirmed.**
- Confirmed:
  - Factory construction per record (`stf-inc/stf_factory.hpp:
    143-147`).
  - Filing in a per-instruction RecordMap, an array of small_vectors
    (`stf-inc/stf_record_map.hpp:466-468`).
- Corrections:
  - Steady-state objects are recycled from a thread-local per-type
    cache and re-filled by unpack_impl (`stf-inc/stf_pool.hpp:
    286-296`), not newly allocated.
  - Factory dispatch goes through a function-pointer table, not a
    virtual call.
  - POD fields arrive through one virtual freadPackedContainer_ per
    record, as a zero-copy view (`stf-inc/stf_compressed_ifstream_
    base.hpp:343-354`). The descriptor is a second virtual read.
  - Each record is filed twice: in the RecordMap and in typed vectors.

**H9. Confirmed.**
- One async decompression, one chunk ahead
  (`stf-inc/stf_compressed_ifstream.hpp:60-101`).
- Chunks are independent frames with offsets and start PCs in the index
  (`stf-inc/stf_compressed_chunked_base.hpp:26-31`), and
  `seekToChunk_` can start at any chunk
  (`stf-inc/stf_compressed_ifstream_base.hpp:377-398`).
- Note: a parallel reader would still have to parse the header in chunk
  0 first.

**H10. Partly confirmed.** The source supports the direction: the
redundancies in sections 3, 6 and 8 are real. The magnitudes cannot be
checked without measurement. My own estimates [E]:

```
Content                         Smaller vs zstd-3 STF
------------------------------- ---------------------
Instructions only               2-4x
Instructions + memory addresses 3-8x (STF cannot omit the data)
Register and memory values      2-5x
```

```
Speed                           Gain [E]
------------------------------- ---------------------------------
Write, library CPU              2-5x
Write, end-to-end Spike         1.1-2x, bounded by the writer's
generation                      share, which UATF-03 measures
Read, STFInstReader             5-15x
```

Reasoning for H10:
- Size. About 42% of Spike-STF M+R bytes are derivable or duplicated
  (section 8, O1 and O4). zstd already removes much of that, so the
  remaining size gain must come from modeling addresses, branches and
  values (O3, O5). Value bytes are close to incompressible, which is
  why the bound is lower when values are carried.
- Write speed. Per-record overhead and the single compression thread
  dominate (section 6.1).
- Read speed. The object path costs about ten calls and container
  operations per record; a direct decoder is a few loads and stores per
  field.

## 8. Opportunities

The gains below are relative to zstd-3 .zstf written by Spike-STF and
are all [E]. Under "Measure", "-03" means UATF-03 (STF baseline) and
"-06" means UATF-06 (uatf benchmark).

**O1. Derive record structure from the opcode.**
- STF behavior: every record carries a tag (`stf-inc/stf_object.hpp:
  412`). Register records carry the register number and type
  (`stf_record_types.hpp:1661-1664`). Memory records carry size, attr
  and type (`:1910-1911`); Spike-STF's attr is always 0
  (`condor:riscv/stf_tracer.h:656`). Direct branches carry their target
  (`:381-383`). The opcode comes last, so the reader cannot predict
  which records follow (`lib/stf_writer.cpp:184-195`).
- Gain: uncompressed M+R drops from 21.8 to about 12.6 B/inst, 1.7x
  [D on E mix]. That removes 2.5 B of tags, 2.2 B of register
  number/type, 1.75 B of memory size/attr/type, 0.7 B of direct-branch
  targets and 2.0 B of duplicated load values. After compression the
  gain is 1.1-1.5x, since zstd already squeezes constant bytes.
- Cost: reader and writer need an RVA23 decoder (aspenapi), which ties
  the format to the ISA, and new extensions need decoder updates.
- Measure: -03, bytes per record type in the uncompressed stream. -06,
  compressed size with and without derived fields.

**O2. Separate streams per field before compression.**
- STF behavior: all records interleave in one byte stream, one frame
  per chunk (`stf-inc/stf_zstd_compressor.hpp:63-86`). Opcodes,
  addresses and data share one LZ window and one entropy model.
- Gain: 1.2-2x. Each stream gets homogeneous statistics.
- Cost: the writer keeps per-stream buffers. The reader merges streams.
  The index needs per-stream offsets.
- Measure: -06, compressed size per stream and total, against -03.

**O3. Model addresses and control flow.**
- STF behavior: a full 64-bit address for every access and every
  vector element (`stf_record_types.hpp:1821`;
  `condor:riscv/stf_tracer.h:653-659`). A 64-bit target for every taken
  branch, including direct ones. The opcode is repeated per
  instruction even though the PC is known (H5).
- Gain: address bytes 3-10x with per-PC stride or delta prediction.
  Instructions-only 2-4x by encoding taken/not-taken bits and indirect
  targets against a static code table. Overall 1.5-3x for mode M.
- Cost: predictor state in the writer and reader, reset at every chunk
  for random access. Decode becomes sequential within a chunk. A code
  table must handle self-modifying code and page remapping.
- Measure: -03, share of compressed bytes in addresses and opcodes.
  -06, bits per access and per instruction.

**O4. Remove duplicated values.**
- STF behavior: under M+R, a scalar load's value is written twice, in
  INST_MEM_CONTENT and in the destination INST_REG
  (`condor:riscv/stf_tracer.h:658, 683`). STF in general also stores
  source values (H4).
- Gain: 2.0 B/inst uncompressed in the mix [D on E], about 9% of M+R;
  1.05-1.2x compressed.
- Cost: the reader keeps a register-file model. Errors propagate.
  Destination logging must be complete and correctly typed (CSR,
  vector, vl/vtype), which Spike-STF does not do today: vl/vtype are
  logged under R, but as INTEGER, like other CSRs.
- Measure: -06.

**O5. Model values.**
- STF behavior: values are raw u64 (`stf_record_types.hpp:1407, 1784`).
- Gain: 1.2-2x on the value streams with last-value, stride or context
  prediction per PC. Little gain on genuinely random data.
- Cost: predictor tables and CPU in both reader and writer.
- Measure: -06, bits per value per workload.

**O6. Tune the compressor.**
- STF behavior: level 3 is the only parameter set
  (`stf-inc/zstd/stf_zstd_compressor.hpp:43`). Chunks are 100k. There
  is no long-distance matching and no dictionary. Spike-STF uses the
  defaults (`condor:riscv/stf_tracer.h:740`).
- Gain: 1.1-1.5x size from a higher level, long mode and larger chunks,
  at the cost of write speed. Partly available inside STF already
  (`stf-inc/stf_writer.hpp:67-69`).
- Cost: low. Larger chunks make seeks slower.
- Measure: -03, sweep the level (1, 3, 9, 19) and chunk size
  (10k-1M); size against write time.

**O7. Parallel compression.**
- STF behavior: one chunk in flight on a new thread per chunk
  (`stf-inc/stf_compressed_ofstream.hpp:136-151`).
- Gain: write throughput up to N x when compression-bound; none when
  the producer is the bottleneck.
- Cost: a thread pool, N chunk buffers of memory, and in-order frame
  writes.
- Measure: -03, producer time blocked in `compression_done_.get()`
  (`:138`) and compressor CPU use.

**O8. Parallel decompression and deeper read-ahead.**
- STF behavior: one chunk ahead, one thread
  (`stf-inc/stf_compressed_ifstream.hpp:60-101`).
- Gain: read throughput when decompression-bound; probably none until
  O9 is done [E].
- Cost: a thread pool and memory for several decompressed chunks.
- Measure: -03, consumer time waiting in `decompress_result_.get()`
  (`:97`).

**O9. A lean read path.**
- STF behavior: per-record objects, factory, cache, RecordMap and
  double filing (section 6.2).
- Gain: 5-15x in records-to-instruction cost. A direct decode into a
  fixed per-instruction struct, or batched struct-of-arrays, does a few
  loads and stores per field.
- Cost: a less general API. Tools that want per-record access need a
  separate view.
- Measure: -03, ns/inst for STFInstReader against raw STFReader against
  decompression alone, plus a profile split. -06, the same for uatf.

**O10. A lean write path.**
- STF behavior: 4 virtual dispatches and 2 asserted fwrite_ calls per
  record, plus ordering checks (section 6.1).
- Gain: 2-5x writer CPU by appending fields straight into the chunk
  buffer with release-mode checks only.
- Cost: less validation at write time; needs a separate checker tool.
- Measure: -03, the writer's share of generation time (a stated
  UATF-03 goal) and ns/record.

**O11. Write the index once.**
- STF behavior: the whole index is rewritten after every chunk, about
  12 n^2 bytes in total (section 5.4).
- Gain: none at SimPoint sizes (1e8: 12 MB). It matters from about 1e9
  instructions (1.2 GB, 1.5e8 calls) and up.
- Cost: crash recovery needs another mechanism, such as a footer
  written at close plus a scan fallback.
- Measure: -03, time in endChunk_ against trace length.

**O12. Seek index with state snapshots.**
- STF behavior: the index stores only offset, start PC and size
  (`stf-inc/stf_compressed_chunked_base.hpp:26-31`). In-chunk seeks
  walk records (`lib/stf_ifstream.cpp:6-18`). vl/vtype, privilege and
  registers are not restored at a chunk start.
- Gain: region extraction and SimPoint entry without replay. No size
  gain.
- Cost: snapshot bytes per chunk. The writer must track state.
- Measure: -03, seek latency against target offset. -06, the same plus
  snapshot overhead.

## 9. Sources

Primary sources, all read for this task:
- stf_lib, https://github.com/sparcians/stf_lib, commit
  da90b0d410877d65849eb89332e392df67a5a2e9 (2026-09-28), as cloned at
  `ext/stf_lib`.
  - Headers in `stf-inc/`: stf_record_types, stf_descriptor,
    stf_enums, stf_object, stf_packed_container, stf_record_interfaces,
    stf_reg_def, stf_serializable_container, stf_writer,
    stf_writer_base, stf_ofstream, stf_ifstream, stf_fstream,
    stf_compressed_*, stf_compression_buffer, zstd/*, stf_factory,
    stf_pool, stf_record_map, stf_inst, stf_inst_reader,
    stf_buffered_reader, stf_reader_base, stf_indexer, stf_pc_tracker,
    stf.
  - Files in `lib/`: stf_writer.cpp, stf_writer_base.cpp,
    stf_ofstream.cpp, stf_ifstream.cpp, stf_fstream.cpp,
    stf_reader.cpp, stf_reader_base.cpp, stf_pc_tracker.cpp.
  - Also `LICENSE`, `README.md`, `CMakeLists.txt` and
    `stfpy/setup.py`.
- Spike-STF: ext/ua-spike, branch origin/vendor/condor-devel, commit
  23ac1a98908b20ac682f9a05d423a24620903cfb (2026-05-08).
  - `riscv/stf_tracer.h`, `riscv/stf_handler.h`,
    `scripts/run-spike-stf.sh`.
  - Supporting Spike files on the same branch: `riscv/decode_macros.h`,
    `riscv/csrs.cc`, `riscv/vector_unit.cc`, `riscv/mmu.cc`,
    `riscv/processor.cc`, `riscv/execute.cc`,
    `riscv/v_ext_macros.h`.
- zstd: system header /usr/include/zstd.h, v1.4.8, line 95. The stf_lib
  build links it (`ext/stf_lib/release/CMakeCache.txt:295`).
- Web: not used. The STF specification
  (https://github.com/sparcians/stf_spec) is cited only as a pointer
  from README.md:8.

Number tags: [S], [D] and [E] are defined in the Summary. Every number
in sections 1-8 carries one of them, or a file:line reference, which
implies [S].

## 10. Corrections

Applied by P_UATF-01a (2026-11-30), from errors reported by P_UATF-02.
Each was checked against source before it was applied.

1. vl/vtype under Spike-STF (P_UATF-01a).
   - Was: Spike-STF never writes vl/vtype, because Spike sets them with
     write_raw, which is not logged.
   - Now: vl and vtype are vector_csr_t, whose write_raw logs. With R,
     vsetvl* and a fault-only-first vl trim emit them as INTEGER
     register records numbered 0xc20/0xc21. vtype is logged only when
     it changes. Without R they are absent.
   - Source: `condor:riscv/csrs.cc:67-70, 1593-1597`,
     `condor:riscv/vector_unit.cc:20-21, 32, 75-89`,
     `condor:riscv/v_ext_macros.h:1387`,
     `condor:riscv/encoding.h:3817-3818`.
   - Changed: Summary (Spike-STF content); 2.1 CSR side effects; 2.2
     fault-only-first and vl / vtype rows; 4.3 CSR bullet; H4; O4 cost.
2. Required header records (P_UATF-01a).
   - Was: table 1.2 marked ISA and INST_IEM "R*" (required by
     STFWriter) and FORCE_PC "O". The header-order note did not list
     them among the records the reader requires.
   - Now: all three are R. The R* legend entry is removed, as no row
     uses it. The header-order note lists them.
   - Source: `lib/stf_reader.cpp:17-20`.
3. TRANSACTION size (P_UATF-01a).
   - Was: 18+ B.
   - Now: 20+ B: descriptor 1, id 8, cycle delta 8, clock 1, metadata
     count 2, then metadata elements and protocol data.
   - Source: `stf-inc/stf_record_types.hpp:2848, 2855, 3066-3072`,
     `stf-inc/stf_clock_id.hpp:17`.
4. Spec versus library (P_UATF-01a).
   - Was: COMMENT, PROCESS_ID_EXT, INST_REG and INST_MEM_ACCESS marked
     "O" with no note.
   - Now: marked "O(4)", with note (4): the published STF spec marks
     them mandatory; stf_lib treats them as optional.
   - Source: stf_lib side `lib/stf_reader.cpp:17-20`,
     `lib/stf_reader_base.cpp:12-16`, `lib/stf_writer.cpp:36-146`;
     spec side misc/uatf_survey.md section 16 (not re-read here).
