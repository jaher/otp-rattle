# otp-rattle — Full BEAM VM & OTP Stdlib Status Ledger

## Program Scope & Roadmap (Updated 2026-12-18)

Target: **a fully functional BEAM VM executing real `erlc`-compiled Erlang/OTP 29.2 `.beam` modules and all `stdlib`/`kernel` libraries**, written in Rattle (`.rt`) with formal invariants proved in AnTT (`.antt`).

- **Phase A — Real Term Representation, Dynamic Heap + Copying GC, Scalable Process/Mailbox**: **DONE** (PROVED in AnTT + COMPILED+RAN under `qemu-x86_64`)
- **Phase B — `.beam` IFF Bytecode Loader + Full OTP 29.2 Opcode Interpreter + Core BIFs**: **DONE** (Loader **202/202** OTP 29.2 `.beam` files; Interpreter **~109 active OTP 29.2 opcodes** + core BIFs; **16/16** `phase_b_suite` **DIFF-CHECKED (real Erlang/OTP 29.2)** with exact `=:=` term equality)
- **Phase C — Execute Real `erlc`/Stdlib Modules (`lists`, `maps`, `proplists`, `queue`, `math`, `string`, etc.) + Per-Module OTP 29.2 Differential Suite**: **IN PROGRESS** (**12/21** initial stdlib suites already **DIFF-CHECKED** passing unmodified: `lists`, `queue`, `ordsets`, `orddict`, `gb_sets`, `gb_trees`, `array`, `base64`, `math`, `binary`, `sofs`, `rand`; expanding BIF coverage for `maps`/`sets`/`dict`/`digraph`/`unicode`/`string`/`uri_string`/`json`)
- **Phase D — Preemptive Reduction Scheduler, Timers, Links/Monitors at Scale, Registry, Two-Version Code Loading (`purge`/`soft_purge`), ETS, Distribution**: **IN PROGRESS** (Preemptive reduction scheduler, `spawn/1,3`, `spawn_link/1,3`, `spawn_monitor/1,3`, `trap_exit`, registry, two-version `CodeServer`, and core `ets` implemented & diff-checked in `phase_b_suite`; expanding timers, ETS `select`/`first`/`next`, and scale/hot-reload/distribution tests)
- **Phase E — Complete OTP 29.2 `stdlib` (98 modules) & `kernel` (104 modules) Sweep + Unmodified OTP Application End-to-End**: Pending
- **Final Phase (Explicitly Deferred by User Order) — Erlang Compiler**: Explicitly out of scope until the full BEAM VM is implemented (loads precompiled `.beam` files from real `erlc`; **not** counted as a current gap).
- **Continuous Counterexample-to-Upstream-Reproducer Loop (`bugs/`)**:
  - Verbatim/traceable mapping from Rattle BEAM modules & AnTT invariants back to OTP C sources (`erts/emulator/beam/beam_emu.c`, `erl_gc.c`, `beam_load.c`, `erl_process.c`, `erl_db.c`, `erl_bif_*.c`, etc.).
  - Proof failures/counterexamples are concretized into deterministic Erlang reproducers and run against real Erlang/OTP 29.2; confirmed divergences go into local `bugs/` with model-fidelity caveats (false-alarm vs missed-bug risk).
  - **STRICT USER ORDER**: Keep all findings strictly local in `bugs/` for user review first — **NEVER** report anything upstream to Erlang/OTP, file issues/PRs, or publish externally.
  - **Out of model scope** (unless later ordered): JIT `beamasm` native code, NIFs, and C drivers.

---

## Verification Labels

- **PROVED**: Checked by AnTT (`antt check` cold cache, 0 holes, 0 axioms) AND independently rechecked by the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`).
- **COMPILED+RAN (x86_64 emulated via qemu-x86_64)**: Compiled from `.rt` source to a real x86-64 Linux ELF binary via native aarch64 `antt` + `rattle/rattle/reference/stage0/stage0.sh --unproved` (verified bootstrap backend, unproved frontend/contracts), with **0 skipped items** in our crates and **0 uncompiled stub functions**, executed under `qemu-x86_64` 7.2.22.
- **DIFF-CHECKED (real Erlang/OTP 29.2)**: Verified directly against real BEAM / Erlang/OTP 29.2 (`stdlib-8.1.3`, `kernel-11.0.5`).
- **UNVERIFIED**: Not verified on this host (full Bazel `rattle` MIR proof-obligation discharge awaits a bootstrapped x86-64 `rattle` compiler).

---

## Toolchain Measurements (aarch64 Host)

- Host: Linux aarch64 (20 cores, 121 GiB RAM, Debian 12 userspace), `anthropics/rattle` @ `3237c1496bb7566637d2bacf51c67d8c984d4e56`.
- Native `antt` + `antt-core`: built in **2m 36.2s**; `cargo test -p antt-core -p antt-native`: **70/71 passed** (1 aarch64 16B stack-alignment delta in `nat_fits_the_stack_margin`).
- Native vs `qemu-x86_64` AnTT benchmark: `lib/native/src/Nat.antt` **0.69s** vs **14.64s** (**21.2x slower**); `lib/src/List.antt` **1.13s** vs **32.51s** (**28.8x slower**). Full `bootstrap.sh` under qemu would take ~50–120+ hours.
- Full Rattle `std` (`core` + `os` + `access` + `heap` + `global` + `alloc` + `std`) stage-0 build: **5m 58.5s** cold (`778 MiB` cached `std-base`); incremental `beam_vm` builds take **~1m 38s**.
- **Documented Rattle Stage-0 Blocker & Workaround**: `rattle/rattle/bootstrap/backend` does not lower hardware `f64` MIR ops (leaving functions using `f64` arithmetic/casts as trap stubs in `stage0`). Routed around cleanly via pure-integer IEEE-754 binary64 bit arithmetic in `crates/beam_vm/src/softfloat.rt` (`Float(u64)`), giving **0 uncompiled functions** and exact wire-level `NEW_FLOAT_EXT` fidelity.

---

## Coverage & Verification Ledger

### 1. Formal AnTT Specifications & Proofs (`./scripts/check_antt.sh`)

Total: **13 modules, 294/294 declarations admitted (1.19s cold), 6,284 kernel items rechecked by slow-kernel `antt-core` (0 holes, 0 axioms)** — **PROVED**.

| Module | OTP C Source Mapping | Status | Proved Invariants |
|---|---|---|---|
| `antt/src/BeamTerm.antt` | `erts/emulator/beam/erl_term.h`, `utils.c` (`cmp`) | **PROVED** (18 decls) | Primary 3-bit tag encode/decode round-trip (`encode_decode_tag`, `encode_decode_payload`), exact 11-kind BEAM total term ordering chain (`beam_rank_chain`) |
| `antt/src/BeamHeap.antt` | `erts/emulator/beam/erl_gc.c` (`do_minor`, `copy_struct`) | **PROVED** (21 decls) | Bump alloc resolves & preserves existing pointers (`alloc_resolves`, `alloc_preserves_old`), forwarding table sharing preservation (`fwd_lookup_insert_same`, `gc_copy_forwarded_no_dup`), empty-root full reclamation (`gc_empty_roots_reclaims_all`) |
| `antt/src/BeamSched.antt` | `erts/emulator/beam/erl_process.c`, `code_ix.c`, `erl_db.c` | **PROVED** (17 decls) | Reduction-budget round-robin preemption (`yield_moves_to_back`, `non_yield_decreases_reds`), two-version code load & `soft_purge` safety (`soft_purge-refuses-lingering`, `soft_purge-clears-when-unused`, `load_shifts_current_to_old`), ETS owner cleanup on exit (`ets_reclaim_owner-clears`) |
| `antt/src/{Types,Mailbox,Runtime}.antt` | `erl_message.c`, `erl_process.c`, `erl_monitors.c`, `register.c`, `time.c` | **PROVED** (94 decls) | Per-sender FIFO preservation, selective receive soundness/length, at-most-once `DOWN` idempotency, untrappable `kill` → `killed`, registry uniqueness/auto-unregister, timer advancement |
| `antt/src/{GenServer,Supervisor,GenStatem,GenEvent,Application,Conformance}.antt` | `lib/stdlib/src/*.erl`, `lib/kernel/src/application_controller.erl` | **PROVED** (144 decls) | Formal behaviour invariants + 15 `refl`-proved OTP conformance traces |

### 2. Rattle BEAM VM (`crates/beam_vm/` — `./scripts/build_beam.sh`)

| Module | OTP C Source Mapping | Status | Verified Coverage |
|---|---|---|---|
| `crates/beam_vm/src/atom.rt` | `erts/emulator/beam/atom.c` | **COMPILED+RAN (qemu-x86_64)** | Dynamic UTF-8 atom table + 64 pre-interned OTP atoms |
| `crates/beam_vm/src/heap.rt` | `erts/emulator/beam/erl_gc.c` | **COMPILED+RAN (qemu-x86_64)** | Dynamic per-process `Heap` (`Cons`, `Tuple`, `Map`, `Binary`/bitstring, `Float`, `BigInt`, `Fun`, `MatchCtx`) + Cheney copying GC (verified compacting 2,006 → 5 live objects preserving all roots) + cross-heap deep copy |
| `crates/beam_vm/src/softfloat.rt` | IEEE-754 binary64 (`erl_arith.c`) | **COMPILED+RAN (qemu-x86_64)** | Pure-integer IEEE-754 `u64` float ops (`add`/`sub`/`mul`/`div`/`cmp`/`from_i64`/`to_i64`/`format`) with 0 stage-0 stubs |
| `crates/beam_vm/src/term.rt` | `erts/emulator/beam/utils.c` (`cmp`, `eq`) | **COMPILED+RAN (qemu-x86_64)** | Full 11-kind Erlang total order (`<`, `==`, `=:=`), BigInt normalization/formatting, sorted maps, Erlang term printer |
| `crates/beam_vm/src/mailbox.rt` | `erts/emulator/beam/erl_message.c` | **COMPILED+RAN (qemu-x86_64)** | Unbounded dynamic mailbox (`Vec<Term>`), `save` pointer (`loop_rec`/`loop_rec_end`/`remove_message`), `recv_marker_*` (verified at 500 messages) |
| `crates/beam_vm/src/process.rt` | `erts/emulator/beam/erl_process.h` | **COMPILED+RAN (qemu-x86_64)** | Dynamic PCB: 256 X-regs, 64 F-regs, Y-stack/call frames, catch/try stack, process dictionary, links, reductions, full-root GC |
| `crates/beam_vm/src/zlib.rt` | RFC 1950 / RFC 1951 (`zlib`) | **COMPILED+RAN (qemu-x86_64)** | Pure Rattle DEFLATE/zlib decompressor (stored, fixed Huffman, dynamic Huffman, LZ77) |
| `crates/beam_vm/src/etf.rt` | `erts/emulator/beam/external.c` | **COMPILED+RAN (qemu-x86_64)** | External Term Format v131 decoder (small/large ints, floats, UTF-8/latin1 atoms, tuples, strings, lists, binaries/bitstrings, bigints, maps, exports, compressed) |
| `crates/beam_vm/src/loader.rt` | `erts/emulator/beam/beam_load.c` | **COMPILED+RAN (qemu-x86_64)** | **202 / 202 (100%)** real OTP 29.2 `stdlib-8.1.3` (98) + `kernel-11.0.5` (104) `.beam` files decoded cleanly (`AtU8` OTP 28/29 compact lengths, `ExpT`, `ImpT`, `FunT`, `StrT`, `LitT`, `Code` all 191 opcodes + `{tr, Reg, Type}` tag 5) |
| `crates/beam_vm/src/{bigint,bs,vm_ops_bs,bifs_math,bifs_data,code_server,ets,vm}.rt` | `beam_emu.c`, `big.c`, `erl_bits.c`, `erl_arith.c`, `erl_bif_*.c`, `code_ix.c`, `erl_db.c`, `erl_process.c` | **COMPILED+RAN (qemu-x86_64) + DIFF-CHECKED (OTP 29.2)** | Full BEAM interpreter (~109 OTP 29.2 opcodes incl. `bs_match`/`bs_create_bin`/UTF-8/16/32, closures, `try`/`catch`/stacktrace, selective receive, maps, records, softfloat, BigInt), preemptive reduction scheduler, two-version `CodeServer`, ETS; **16/16** `phase_b_suite` + **12/21** unmodified OTP 29.2 `stdlib` modules passing exact `=:=` differential checks (`build/beam_vm.x86_64`, 0 skipped items, 0 stubs) |
| Full Bazel MIR proof discharge (`bazel build //crates/beam_vm`) | — | **UNVERIFIED** | Awaits bootstrapped x86-64 `rattle` |

### 3. Baseline Core-Only OTP Crates (Retained from Initial Milestone)

| Artifact | Status | Details |
|---|---|---|
| `crates/otp_runtime`, `crates/otp_behaviours`, `crates/otp_tests` (21 tests), `crates/otp_example` | **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** | Retained as baseline verified core-only OTP reference (`build/otp_tests.x86_64`, `build/otp_example.x86_64`, exit 0) |
| `diff_tests/otp_diff_verify.escript` | **DIFF-CHECKED (real Erlang/OTP 29.2)** | 11/11 live BEAM checks passing |
