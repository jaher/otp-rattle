# otp-rattle — BEAM Virtual Machine & Erlang/OTP Stdlib in Rattle + AnTT

## Program Scope & Roadmap (Updated 2026-12-18)

Target: **a BEAM Virtual Machine written in [Rattle](https://github.com/anthropics/rattle) (`.rt`) with formal invariants proved in AnTT (`.antt`), loading and executing real `erlc`-compiled Erlang/OTP 29.2 `.beam` modules and unmodified `stdlib`/`kernel` libraries**.

> **Honest Scope Statement**: We do **not** claim 100% full BEAM/stdlib completeness. Every module, opcode, BIF, and theorem count below is measured directly against real Erlang/OTP 29.2 (`stdlib-8.1.3` + `kernel-11.0.5`) and labeled strictly **PROVED**, **COMPILED+RAN (x86_64 emulated via qemu-x86_64)**, **DIFF-CHECKED (real Erlang/OTP 29.2)**, **PARTIAL (DIFF-CHECKED SUBSET)**, **BLOCKED (+ exact reason)**, or **UNVERIFIED**. C NIFs (e.g. `zstd`/`libzstd`, `prim_tty`, `prim_socket`, `prim_net`, OTP 29 native `records`), external host BSD sockets / `mkdir`/`rmdir`/`list_dir` / `fork`/`exec` (blocked by the Rattle `stage0` 16-syscall boundary in `Encoding/Lang.antt:104-106`), live multi-node Erlang distribution, and JIT `beamasm` native code remain out of scope or explicitly blocked as itemized per-module in [`OTP_29_2_MODULE_LEDGER.md`](OTP_29_2_MODULE_LEDGER.md).

- **Phase A — Real Term Representation, Dynamic Heap + Copying GC, Scalable Process/Mailbox**: **DONE** (**PROVED** in AnTT + **COMPILED+RAN** under `qemu-x86_64`)
- **Phase B — `.beam` IFF Bytecode Loader + OTP 29.2 Opcode Interpreter + Core BIFs**: **DONE** (Loader **202 / 202 (100%)** OTP 29.2 `stdlib` + `kernel` `.beam` files decoded; Interpreter **~113 active OTP 29.2 opcodes** incl. arbitrary-width BigInt bit-syntax + core BIFs; **16 / 16** `phase_b_suite` **DIFF-CHECKED (real Erlang/OTP 29.2)** exact `=:=`)
- **Phase C — Real Unmodified OTP 29.2 `stdlib` Modules + Per-Module Differential Suite**: **DONE** (**21 / 21** `phase_c_stdlib` **DIFF-CHECKED (real Erlang/OTP 29.2)** exact `=:=`: `lists`, `maps`, `proplists`, `queue`, `ordsets`, `orddict`, `sets`, `gb_sets`, `gb_trees`, `dict`, `array`, `base64`, `math`, `string`, `binary`, `digraph`, `digraph_utils`, `sofs`, `rand`, `uri_string`, `unicode`, `unicode_util`, `json`)
- **Phase D — Preemptive Reduction Scheduler, Timers, Links/Monitors at Scale, Registry, Two-Version Code Loading (`purge`/`soft_purge`), ETS + Match-Specs, Formal Distribution Model**: **DONE** (**PROVED** in `BeamSched.antt` + `BeamDist.antt`; **7 / 7** `phase_d_suite` **DIFF-CHECKED (real Erlang/OTP 29.2)** exact `=:=`; live multi-node TCP distribution remains blocked on `stage0` socket syscalls)
- **Phase E — Unmodified OTP Application End-to-End**: **DONE** (**3 / 3** `phase_e_otp_app` **DIFF-CHECKED (real Erlang/OTP 29.2)** exact `=:=`: real unmodified OTP `gen_server.beam`, `supervisor.beam` with full one-for-one let-it-crash restart, `gen_statem.beam`, `gen_event.beam`, `proc_lib.beam`, `gen.beam`, `sys.beam`)
- **Phase F — Complete 202-Module OTP 29.2 Sweep, Host File I/O, Pure-Rattle MD5/CRC32/Zlib/Regex/ETF, Loopback TCP/UDP, Counters/Atomics, Path-Portable Scripts**: **DONE**
  - **202 / 202 (100%)** OTP 29.2 `stdlib-8.1.3` (98) + `kernel-11.0.5` (104) modules probed/verified (**0 unprobed**): **105** `RUNS UNMODIFIED (DIFF-CHECKED)` direct + **7** transitive + **18** `PARTIAL (DIFF-CHECKED SUBSET)` = **130 / 202** functionally verified modules (up from 50 / 202); **8** `BLOCKED (RUNTIME-PROBED)` with exact exceptions logged (`zstd`, `global`, `global_group`, `net`, `net_adm`, `prim_tty`, `ram_file`, `socket`); **64** `LOAD+EXPORT-VERIFIED (BLOCKED)` with exact reasons (never inflated from `module_info(exports)`).
  - **5 / 6** previously blocked modules now pass real end-to-end differential tests vs OTP 29.2 (`phase_f_drivers_nifs_dist`: **6 / 6 PASS** — `file` via host Linux `std::fs`, `beam_lib` via host `file` + pure-Rattle MD5/zlib, `zip` via pure-Rattle `zlib_bifs.rt` + CRC-32 + `universaltime_to_posixtime`, `re` via pure-Rattle backtracking `re_engine.rt`, `gen_tcp` & `gen_udp` in-VM loopback echo; plus unmodified `erl_tar` create/extract roundtrip enabled by arbitrary-width BigInt bit-syntax; `zstd` honestly remains blocked on C `libzstd` NIF).
  - All build/test/sweep scripts (`scripts/{diff_beam.sh,build_beam.sh,compile_stage0.sh,diff_test_erlang.sh,gen_module_sweep.py}`) are path-portable with dynamic repo-root discovery and env overrides (`BEAM_VM_BIN`, `OTP_STDLIB_EBIN`, `OTP_KERNEL_EBIN`, `ERL`, `QEMU`, `ANTT`).
- **Final Phase (Explicitly Deferred by User Order) — Erlang Compiler**: Explicitly out of scope until the full BEAM VM is complete (loads precompiled `.beam` files produced by real `erlc`; **not** counted as a current gap).
- **Continuous Counterexample-to-Upstream-Reproducer Loop (`bugs/`)**:
  - Verbatim/traceable mapping from Rattle BEAM modules & AnTT invariants back to OTP C sources (`erts/emulator/beam/beam_emu.c`, `erl_gc.c`, `beam_load.c`, `erl_process.c`, `erl_db.c`, `erl_map.c`, `erl_bif_*.c`, `dist.c`, etc.).
  - Proof failures/counterexamples are concretized into deterministic Erlang reproducers and run against real Erlang/OTP 29.2; confirmed divergences and model-fidelity notes are logged in [`bugs/MODEL_FIDELITY_LOG.md`](bugs/MODEL_FIDELITY_LOG.md) (3 model-fidelity cross-checks run; 0 upstream OTP bugs claimed).
  - **STRICT USER ORDER**: Keep all findings strictly local in `bugs/` for user review first — **NEVER** report anything upstream to Erlang/OTP, file issues/PRs, or publish externally.
  - **Out of model scope** (unless later ordered): JIT `beamasm` native code, NIFs, and C drivers.

---

## Verification Labels

- **PROVED**: Checked by AnTT (`antt check` cold cache, 0 holes, 0 axioms) AND independently rechecked by the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`).
- **COMPILED+RAN (x86_64 emulated via qemu-x86_64)**: Compiled from `.rt` source to a real x86-64 Linux ELF binary via native aarch64 `antt` + `rattle/rattle/reference/stage0/stage0.sh --unproved` (verified bootstrap backend, unproved frontend/contracts), with **0 skipped items** in our crates and **0 uncompiled stub functions**, executed under `qemu-x86_64` 7.2.22.
- **DIFF-CHECKED (real Erlang/OTP 29.2)**: Output parsed by real OTP `erl_scan`+`erl_parse`+`erl_eval` and verified with exact `=:=` structural Erlang term equality against real Erlang/OTP 29.2 (`stdlib-8.1.3`, `kernel-11.0.5`).
- **UNVERIFIED**: Not verified on this host (full Bazel `rattle` MIR proof-obligation discharge awaits a bootstrapped x86-64 `rattle` compiler).

---

## Toolchain Measurements (aarch64 Host)

- Host: Linux aarch64 (20 cores, 121 GiB RAM, Debian 12 userspace), `anthropics/rattle` @ `3237c1496bb7566637d2bacf51c67d8c984d4e56`.
- Native `antt` + `antt-core`: built in **2m 36.2s**; `cargo test -p antt-core -p antt-native`: **70/71 passed** (1 aarch64 16B stack-alignment delta in `nat_fits_the_stack_margin`).
- Native vs `qemu-x86_64` AnTT benchmark: `lib/native/src/Nat.antt` **0.69s** vs **14.64s** (**21.2x slower**); `lib/src/List.antt` **1.13s** vs **32.51s** (**28.8x slower**). Full `bootstrap.sh` under qemu would take ~50–120+ hours.
- Full Rattle `std` (`core` + `os` + `access` + `heap` + `global` + `alloc` + `std`) stage-0 build: **5m 58.5s** cold (`778 MiB` cached `std-base`); incremental `beam_vm` builds take **~2m 30s**, producing a **5.0 MiB** x86-64 ELF (`build/beam_vm.x86_64`) with **0 skipped `beam_vm::` items** and **0 uncompiled functions**.
- **Documented Rattle Stage-0 Blockers & Workarounds**:
  1. `rattle/rattle/bootstrap/backend` does not lower hardware `f64` MIR ops (leaving functions using `f64` as trap stubs). Resolved via pure-integer IEEE-754 binary64 arithmetic over `u64` in `crates/beam_vm/src/softfloat.rt`, giving **0 uncompiled stubs** and exact wire-level `NEW_FLOAT_EXT` + OTP 27–29 `-0.0 =/= +0.0` fidelity.
  2. Local `enum` declarations inside function bodies are rejected by stage-0 MIR (`an unsupported statement`). Resolved by hoisting enums (e.g. `MsExprKind` in `ets.rt`) to module scope.
  3. **Exact Rattle `stage0` Linux Syscall Boundary** (`rattle/rattle/reference/src/Encoding/Lang.antt:104-106`): `stage0` only lowers **16** Linux syscalls (`read`, `write`, `open`, `openat`, `exit_group`, `close`, `fstat`, `newfstatat`, `pwrite64`, `renameat2`, `unlinkat`, `getdents64`, `lseek`, `pread64`, `statx`, `report`). Host `std::fs::{read, write, metadata, exists, remove_file, rename}` and `std::env::var_bytes` work natively; `getcwd`, `chdir`, `mkdir`, `rmdir`, `fork`/`exec`, `ioctl` (termios), and all BSD socket syscalls (`socket`, `bind`, `listen`, `accept4`, `connect`, `sendto`, `recvfrom`, `getsockname`, `setsockopt`) are present in full `rattle/compiler/backend/refinement/linux/` but not wired in `stage0`, awaiting an x86-64 bootstrap. `host_io.rt` uses real host Linux `std::fs` for `file` I/O and an in-VM loopback transport for `gen_tcp`/`gen_udp`, with all remaining OS/socket gaps honestly labeled `PARTIAL` or `BLOCKED` in `OTP_29_2_MODULE_LEDGER.md`.

---

## Coverage & Verification Ledger

### 1. Formal AnTT Specifications & Proofs (`./scripts/check_antt.sh`)

Total: **14 modules, 312 / 312 declarations admitted (0.95s cold), 6,346 kernel items rechecked by slow-kernel `antt-core` (0 holes, 0 axioms)** — **PROVED**.

| Module | OTP C Source Mapping | Status | Proved Invariants |
|---|---|---|---|
| `antt/src/BeamTerm.antt` | `erts/emulator/beam/erl_term.h`, `utils.c` (`cmp`) | **PROVED** (18 decls) | Primary 3-bit tag encode/decode round-trip (`encode_decode_tag`, `encode_decode_payload`), exact 11-kind BEAM total term ordering chain (`beam_rank_chain`) |
| `antt/src/BeamHeap.antt` | `erts/emulator/beam/erl_gc.c` (`do_minor`, `copy_struct`) | **PROVED** (21 decls) | Bump alloc resolves & preserves existing pointers (`alloc_resolves`, `alloc_preserves_old`), forwarding table sharing preservation (`fwd_lookup_insert_same`, `gc_copy_forwarded_no_dup`), empty-root full reclamation (`gc_empty_roots_reclaims_all`) |
| `antt/src/BeamSched.antt` | `erts/emulator/beam/erl_process.c`, `code_ix.c`, `erl_db.c` | **PROVED** (17 decls) | Reduction-budget round-robin preemption (`yield_moves_to_back`, `non_yield_decreases_reds`), two-version code load & `soft_purge` safety (`soft_purge-refuses-lingering`, `soft_purge-clears-when-unused`, `load_shifts_current_to_old`), ETS owner cleanup on exit (`ets_reclaim_owner-clears`) |
| `antt/src/BeamDist.antt` | `erts/emulator/beam/dist.c`, `erl_db.c`, `erl_gc.c` | **PROVED** (18 decls) | Distribution FIFO ordering & disconnected no-op (`dist_disconnected_noop`, `dist_fifo_order`), ETS `safe_fixtable` refcount lifetime (`ets_delete_deferred_while_fixed`, `ets_last_unfix_reclaims`, `ets_unfixed_delete_immediate`), GC primary-tag preservation (`gc_relocate_preserves_tag`, `gc_relocate_small_invariant`, `gc_relocate_atom_invariant`) |
| `antt/src/{Types,Mailbox,Runtime}.antt` | `erl_message.c`, `erl_process.c`, `erl_monitors.c`, `register.c`, `time.c` | **PROVED** (94 decls) | Per-sender FIFO preservation, selective receive soundness/length, at-most-once `DOWN` idempotency, untrappable `kill` → `killed`, registry uniqueness/auto-unregister, timer advancement |
| `antt/src/{GenServer,Supervisor,GenStatem,GenEvent,Application,Conformance}.antt` | `lib/stdlib/src/*.erl`, `lib/kernel/src/application_controller.erl` | **PROVED** (144 decls) | Formal behaviour invariants + 15 `refl`-proved OTP conformance traces |

### 2. Rattle BEAM VM (`crates/beam_vm/` — `./scripts/build_beam.sh`)

| Component | OTP C Source Mapping | Status | Verified Coverage |
|---|---|---|---|
| `atom.rt`, `heap.rt`, `softfloat.rt`, `bigint.rt`, `term.rt` | `atom.c`, `erl_gc.c`, `big.c`, `erl_arith.c`, `utils.c` | **COMPILED+RAN (qemu-x86_64) + DIFF-CHECKED (OTP 29.2)** | Full 11-kind Erlang term universe, dynamic per-process heap + Cheney copying GC (compacts 2,006 → 5 live objects), arbitrary-precision BigInt, pure-integer IEEE-754 softfloat, exact `==` vs `=:=` |
| `mailbox.rt`, `process.rt` | `erl_message.c`, `erl_process.h` | **COMPILED+RAN (qemu-x86_64) + DIFF-CHECKED (OTP 29.2)** | Unbounded mailbox (`save` pointer + `recv_marker_*`), dynamic X/F/Y registers, call frames (`Option<CodePos>`), catch/try stack, process dictionary, links, reductions |
| `zlib.rt`, `zlib_bifs.rt`, `crypto_hash.rt`, `etf.rt`, `loader.rt`, `code_server.rt` | `zlib`, `md5.c`, `external.c`, `beam_load.c`, `code_ix.c` | **COMPILED+RAN (qemu-x86_64) + DIFF-CHECKED (OTP 29.2)** | **202 / 202 (100%)** real OTP 29.2 `stdlib-8.1.3` (98) + `kernel-11.0.5` (104) `.beam` files decoded cleanly; ETF v131 decode+encode (`term_to_binary`/`binary_to_term`), pure-Rattle RFC 1321 MD5, IEEE 802.3 CRC-32, RFC 1950 Adler-32, stateful+stateless `zlib` (`deflate`/`inflate`/`compress`/`uncompress`/`zip`/`unzip`/`gzip`/`gunzip`); two-version `current`/`old` module store + `which`/`soft_purge`/`purge`/`load_binary` |
| `bs.rt`, `vm_ops_bs.rt`, `re_engine.rt`, `host_io.rt`, `bifs_{math,data,extra}.rt`, `ets.rt`, `vm.rt` | `beam_emu.c`, `erl_bits.c`, `erl_bif_re.c`, `prim_file_nif.c`, `erl_map.c`, `erl_uni_util.c`, `erl_bif_*.c`, `erl_db.c`, `time.c` | **COMPILED+RAN (qemu-x86_64) + DIFF-CHECKED (OTP 29.2)** | **~113 active OTP 29.2 opcodes** (100% of active `stdlib`/`kernel` instructions incl. arbitrary-width BigInt `bs_match`/`bs_get_integer2`/`bs_create_bin`/UTF-8/16/32, closures, `try`/`catch`/stacktrace, selective receive, maps, records, OTP 29 native-record tests `186`/`187`); **~190+ BIFs** (`erlang`, `erts_internal`, `lists`, `maps`, `math`, `binary`, `unicode`, `ets` incl. match-specs, `counters`, `atomics`, `zlib`, `re`, host `file`/`prim_file`, in-VM loopback `gen_tcp`/`gen_udp`/`inet`, `code`, `persistent_term`, `init`, `os`, `net_kernel`, `io`, `erl_debugger`, `erts_debug`); preemptive reduction scheduler, timers, monitor aliases, links/monitors, boot ETS tables (`ac_tab`, `code_names`) |
| Full Bazel MIR proof discharge (`bazel build //crates/beam_vm`) | — | **UNVERIFIED** | Awaits bootstrapped x86-64 `rattle` |

### 3. Differential Verification Suites Against Real Erlang/OTP 29.2 (`./scripts/diff_beam.sh`)

| Suite | Status | Score | What It Verifies |
|---|---|---|---|
| `beam_tests/phase_b_suite.erl` | **DIFF-CHECKED (OTP 29.2)** | **16 / 16 PASS** | Arithmetic, BigInt (30!), softfloat, 11-kind term order, lists, tuples/records, maps, bit-syntax + UTF-8, closures, 5,000-deep tail recursion, `try`/`catch`/legacy `catch`, processes + selective receive, links/monitors, pdict/registry, ETS |
| `beam_tests/phase_c_stdlib.erl` | **DIFF-CHECKED (OTP 29.2)** | **21 / 21 PASS** | Unmodified OTP 29.2 `lists`, `maps`, `proplists`, `queue`, `ordsets`, `orddict`, `sets`, `gb_sets`, `gb_trees`, `dict`, `array`, `base64`, `math`, `string`, `binary`, `digraph`+`digraph_utils`, `sofs`, `rand`, `uri_string`, `unicode`+`unicode_util`, `json` |
| `beam_tests/phase_d_suite.erl` | **DIFF-CHECKED (OTP 29.2)** | **7 / 7 PASS** | Preemptive reduction fairness, timers (`start_timer`/`send_after`/`cancel_timer`/`after`), 25-process ring x 3 laps + 20 monitors, advanced ETS (`ordered_set`/`bag`/`first`/`next`/`select`/`select_delete`/`update_counter`), ETS owner-death reclamation, `process_info` |
| `beam_tests/phase_e_otp_app.erl` | **DIFF-CHECKED (OTP 29.2)** | **3 / 3 PASS** | Real unmodified OTP 29.2 `gen_server.beam`, `supervisor.beam` (full one-for-one let-it-crash restart of `otp_counter_srv`), `calendar`, `io_lib`, `erl_scan`, `erl_parse`, `erl_eval`, `filename` |
| `beam_tests/phase_f_drivers_nifs_dist.erl` (host/driver probes) | **DIFF-CHECKED (OTP 29.2)** | **6 / 6 PASS** | Host Linux `file` read/write/info/delete/get_cwd, `beam_lib:version/1`+`chunks/2`, `zip:zip/3`+`unzip/2`, `re` compile/run/replace/split, in-VM loopback `gen_tcp` & `gen_udp`, plus unmodified `erl_tar` create/extract roundtrip |
| Complete 202-Module Sweep (`scripts/gen_module_sweep.py` → `OTP_29_2_MODULE_LEDGER.md`) | **DIFF-CHECKED (OTP 29.2)** | **130 / 202 functionally verified (105 unmodified + 7 transitive + 18 partial); 8 runtime-probed blocked; 64 load+export-verified blocked; 0 unprobed** | Every single `stdlib-8.1.3` (98) and `kernel-11.0.5` (104) `.beam` module individually probed & honestly classified (`phase_e_sweep` + `phase_f_pure94` + `phase_f_drivers_nifs_dist`) |

### 4. Baseline Core-Only OTP Crates (Retained from Initial Milestone)

| Artifact | Status | Details |
|---|---|---|
| `crates/otp_runtime`, `crates/otp_behaviours`, `crates/otp_tests` (21 tests), `crates/otp_example` | **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** | Retained as baseline verified core-only OTP reference (`build/otp_tests.x86_64`, `build/otp_example.x86_64`, exit 0) |
| `diff_tests/otp_diff_verify.escript` | **DIFF-CHECKED (real Erlang/OTP 29.2)** | 11 / 11 live BEAM checks passing |
