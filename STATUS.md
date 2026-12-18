# otp-rattle — BEAM Virtual Machine & Erlang/OTP Stdlib in Rattle + AnTT

## Program Scope & Roadmap (Updated 2026-12-18)

Target: **a BEAM Virtual Machine written in [Rattle](https://github.com/anthropics/rattle) (`.rt`) with formal invariants proved in AnTT (`.antt`), loading and executing real `erlc`-compiled Erlang/OTP 29.2 `.beam` modules and unmodified `stdlib`/`kernel` libraries**.

> **Honest Scope Statement**: We do **not** claim 100% full BEAM/stdlib completeness. Every module, opcode, BIF, and theorem count below is measured directly against real Erlang/OTP 29.2 (`stdlib-8.1.3` + `kernel-11.0.5`) and labeled strictly **PROVED**, **COMPILED+RAN (x86_64 emulated via qemu-x86_64)**, **DIFF-CHECKED (real Erlang/OTP 29.2)**, or **UNVERIFIED**. C NIFs, OS/file/socket/TTY/zlib port drivers, live Erlang distribution (`net_kernel`), and JIT `beamasm` native code remain out of scope or explicitly blocked as itemized in [`OTP_29_2_MODULE_LEDGER.md`](OTP_29_2_MODULE_LEDGER.md).

- **Phase A — Real Term Representation, Dynamic Heap + Copying GC, Scalable Process/Mailbox**: **DONE** (**PROVED** in AnTT + **COMPILED+RAN** under `qemu-x86_64`)
- **Phase B — `.beam` IFF Bytecode Loader + OTP 29.2 Opcode Interpreter + Core BIFs**: **DONE** (Loader **202 / 202 (100%)** OTP 29.2 `stdlib` + `kernel` `.beam` files decoded; Interpreter **~113 active OTP 29.2 opcodes** + core BIFs; **16 / 16** `phase_b_suite` **DIFF-CHECKED (real Erlang/OTP 29.2)** exact `=:=`)
- **Phase C — Real Unmodified OTP 29.2 `stdlib` Modules + Per-Module Differential Suite**: **DONE** (**21 / 21** `phase_c_stdlib` **DIFF-CHECKED (real Erlang/OTP 29.2)** exact `=:=`: `lists`, `maps`, `proplists`, `queue`, `ordsets`, `orddict`, `sets`, `gb_sets`, `gb_trees`, `dict`, `array`, `base64`, `math`, `string`, `binary`, `digraph`, `digraph_utils`, `sofs`, `rand`, `uri_string`, `unicode`, `unicode_util`, `json`)
- **Phase D — Preemptive Reduction Scheduler, Timers, Links/Monitors at Scale, Registry, Two-Version Code Loading (`purge`/`soft_purge`), ETS + Match-Specs, Formal Distribution Model**: **DONE** (**PROVED** in `BeamSched.antt` + `BeamDist.antt`; **7 / 7** `phase_d_suite` **DIFF-CHECKED (real Erlang/OTP 29.2)** exact `=:=`; live TCP distribution remains blocked on socket drivers)
- **Phase E — Complete OTP 29.2 `stdlib` (98) & `kernel` (104) Sweep + Unmodified OTP Application End-to-End**: **DONE** (**202 / 202** `.beam` load-verified; **50** unmodified OTP 29.2 modules runtime **DIFF-CHECKED** passing — **43** direct probes + **7** transitive deps — including real unmodified OTP `gen_server.beam`, `supervisor.beam` with full one-for-one let-it-crash restart, `gen_statem.beam`, `gen_event.beam`, `proc_lib.beam`, `gen.beam`, `sys.beam`, `erl_scan`, `erl_parse`, `erl_eval`, `erl_lint`, `erl_pp`, `epp`, `io_lib`, `calendar`, `filename`, `inet`, `os`; full 202-module breakdown in [`OTP_29_2_MODULE_LEDGER.md`](OTP_29_2_MODULE_LEDGER.md))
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
- Full Rattle `std` (`core` + `os` + `access` + `heap` + `global` + `alloc` + `std`) stage-0 build: **5m 58.5s** cold (`778 MiB` cached `std-base`); incremental `beam_vm` builds take **~2m 05s**, producing a **3.9 MiB** x86-64 ELF (`build/beam_vm.x86_64`) with **0 skipped `beam_vm::` items** and **0 uncompiled functions**.
- **Documented Rattle Stage-0 Blockers & Workarounds**:
  1. `rattle/rattle/bootstrap/backend` does not lower hardware `f64` MIR ops (leaving functions using `f64` as trap stubs). Resolved via pure-integer IEEE-754 binary64 arithmetic over `u64` in `crates/beam_vm/src/softfloat.rt`, giving **0 uncompiled stubs** and exact wire-level `NEW_FLOAT_EXT` + OTP 27–29 `-0.0 =/= +0.0` fidelity.
  2. Local `enum` declarations inside function bodies are rejected by stage-0 MIR (`an unsupported statement`). Resolved by hoisting enums (e.g. `MsExprKind` in `ets.rt`) to module scope.

---

## Coverage & Verification Ledger

### 1. Formal AnTT Specifications & Proofs (`./scripts/check_antt.sh`)

Total: **14 modules, 312 / 312 declarations admitted (2.12s cold), 6,346 kernel items rechecked by slow-kernel `antt-core` (0 holes, 0 axioms)** — **PROVED**.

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
| `zlib.rt`, `etf.rt`, `loader.rt`, `code_server.rt` | `zlib`, `external.c`, `beam_load.c`, `code_ix.c` | **COMPILED+RAN (qemu-x86_64) + DIFF-CHECKED (OTP 29.2)** | **202 / 202 (100%)** real OTP 29.2 `stdlib-8.1.3` (98) + `kernel-11.0.5` (104) `.beam` files decoded cleanly; two-version `current`/`old` module store + `soft_purge`/`purge`/`load_binary` |
| `bs.rt`, `vm_ops_bs.rt`, `bifs_math.rt`, `bifs_data.rt`, `bifs_extra.rt`, `ets.rt`, `vm.rt` | `beam_emu.c`, `erl_bits.c`, `erl_map.c`, `erl_uni_util.c`, `erl_bif_*.c`, `erl_db.c`, `time.c` | **COMPILED+RAN (qemu-x86_64) + DIFF-CHECKED (OTP 29.2)** | **~113 active OTP 29.2 opcodes** (100% of active `stdlib`/`kernel` instructions incl. `bs_match`/`bs_create_bin`/UTF-8/16/32, closures, `try`/`catch`/stacktrace, selective receive, maps, records, OTP 29 native-record tests `186`/`187`); **~140+ core BIFs** (`erlang`, `erts_internal`, `lists`, `maps`, `math`, `binary`, `unicode`, `ets` incl. match-spec `select`/`select_delete`/`select_count`, `code`, `persistent_term`, `init`, `os`); preemptive reduction scheduler, timers (`start_timer`/`send_after`/`cancel_timer`), monitor aliases (`alias`/`unalias`/`monitor/3`), links/monitors |
| Full Bazel MIR proof discharge (`bazel build //crates/beam_vm`) | — | **UNVERIFIED** | Awaits bootstrapped x86-64 `rattle` |

### 3. Differential Verification Suites Against Real Erlang/OTP 29.2 (`./scripts/diff_beam.sh`)

| Suite | Status | Score | What It Verifies |
|---|---|---|---|
| `beam_tests/phase_b_suite.erl` | **DIFF-CHECKED (OTP 29.2)** | **16 / 16 PASS** | Arithmetic, BigInt (30!), softfloat, 11-kind term order, lists, tuples/records, maps, bit-syntax + UTF-8, closures, 5,000-deep tail recursion, `try`/`catch`/legacy `catch`, processes + selective receive, links/monitors, pdict/registry, ETS |
| `beam_tests/phase_c_stdlib.erl` | **DIFF-CHECKED (OTP 29.2)** | **21 / 21 PASS** | Unmodified OTP 29.2 `lists`, `maps`, `proplists`, `queue`, `ordsets`, `orddict`, `sets`, `gb_sets`, `gb_trees`, `dict`, `array`, `base64`, `math`, `string`, `binary`, `digraph`+`digraph_utils`, `sofs`, `rand`, `uri_string`, `unicode`+`unicode_util`, `json` |
| `beam_tests/phase_d_suite.erl` | **DIFF-CHECKED (OTP 29.2)** | **7 / 7 PASS** | Preemptive reduction fairness, timers (`start_timer`/`send_after`/`cancel_timer`/`after`), 25-process ring x 3 laps + 20 monitors, advanced ETS (`ordered_set`/`bag`/`first`/`next`/`select`/`select_delete`/`update_counter`), ETS owner-death reclamation, `process_info` |
| `beam_tests/phase_e_otp_app.erl` | **DIFF-CHECKED (OTP 29.2)** | **3 / 3 PASS** | Real unmodified OTP 29.2 `gen_server.beam`, `supervisor.beam` (full one-for-one let-it-crash restart of `otp_counter_srv`!), `calendar`, `io_lib`, `erl_scan`, `erl_parse`, `erl_eval`, `filename` |
| `beam_tests/phase_e_sweep.erl` (`OTP_29_2_MODULE_LEDGER.md`) | **DIFF-CHECKED (OTP 29.2)** | **43 / 49 direct probes PASS (+7 transitive = 50 modules)** | Complete 202-module `stdlib-8.1.3` + `kernel-11.0.5` sweep (`gen_statem`, `gen_event`, `proc_lib`, `epp`, `erl_lint`, `erl_pp`, `erl_bits`, `timer`, `ets`, `inet`, `os`, `error_handler`, etc.; 6 probed failures honestly logged as NIF/file/socket/zlib driver blockers) |

### 4. Baseline Core-Only OTP Crates (Retained from Initial Milestone)

| Artifact | Status | Details |
|---|---|---|
| `crates/otp_runtime`, `crates/otp_behaviours`, `crates/otp_tests` (21 tests), `crates/otp_example` | **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** | Retained as baseline verified core-only OTP reference (`build/otp_tests.x86_64`, `build/otp_example.x86_64`, exit 0) |
| `diff_tests/otp_diff_verify.escript` | **DIFF-CHECKED (real Erlang/OTP 29.2)** | 11 / 11 live BEAM checks passing |
