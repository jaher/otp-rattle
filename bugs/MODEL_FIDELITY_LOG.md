# Counterexample-to-Reproducer & Model-Fidelity Audit Log (LOCAL ONLY)

> **STRICT CONSTRAINT (User Order 2026-12-18)**: All entries in `bugs/` remain strictly local in this repository for user review first. **DO NOT** file upstream Erlang/OTP issues, PRs, forum posts, or publish externally without explicit user approval.

---

## Audit Entry 001 — ETS `safe_fixtable` Refcount vs `ets:delete/1` Visibility (`BeamDist.antt` ↔ `erts/emulator/beam/erl_db.c`)

- **Date**: 2026-12-18
- **AnTT Model**: `antt/src/BeamDist.antt` (`ets_delete_deferred_while_fixed`, `ets_last_unfix_reclaims`, `ets_unfixed_delete_immediate`)
- **OTP C Source**: `erts/emulator/beam/erl_db.c` (`db_fixtable_hash`, `ets_delete_1`, `free_fixations`)
- **Concretized Reproducer (run on Erlang/OTP 29.2)**:
  ```erlang
  T = ets:new(fix_probe, [set]),
  ets:insert(T, {a, 1}),
  true = ets:safe_fixtable(T, true),
  Before = ets:info(T, safe_fixed),
  ets:delete(T),
  After = ets:info(T, size),
  {Before, After}.
  ```
- **Observed OTP 29.2 Result**: `Before = {{_, _, _}, [{Self, 1}]}`, `After = undefined`.
- **Classification**: **MODEL-FIDELITY NOTE (Not an upstream OTP bug)**.
  - *False-alarm caveat*: `BeamDist.antt`'s `ets_is_alive` flag models **memory-allocation / key-slot lifetime** (deferring physical deallocation until `fix_refcount == 0` so concurrent `ets:next/2` traversals do not suffer use-after-free). In real OTP `erl_db.c`, `ets:delete/1` immediately revokes *external table visibility* (`ets:info/2` returns `undefined`), while keeping internal `DbTable` memory refcounted until the table's fixation records are freed.
  - *Missed-bug risk*: Because `BeamDist.antt` models a single boolean `alive` rather than splitting `(visible, mem_allocated)`, it cannot by itself detect a C bug where `visible` is cleared while an active concurrent traversal dereferences a deleted slot without holding `fix_refcount`. Splitting `(visible, mem_allocated)` is a natural strengthening for future passes.

---

## Audit Entry 002 — IEEE-754 Signed Zero (`-0.0` vs `+0.0`) under `=:=` and Map Keys (`BeamTerm.antt` ↔ `erts/emulator/beam/utils.c`, `erl_map.c`)

- **Date**: 2026-12-18
- **AnTT Model / Rattle VM**: `antt/src/BeamTerm.antt` + `crates/beam_vm/src/{softfloat,term}.rt`
- **OTP C Source**: `erts/emulator/beam/utils.c` (`eq`, `cmp`), `erl_map.c` (OTP 27+ IEEE-754 signed zero distinction)
- **Concretized Reproducer (run on Erlang/OTP 29.2)**:
  ```erlang
  NegZ = -0.0, PosZ = 0.0,
  M = #{NegZ => neg, PosZ => pos},
  {NegZ == PosZ, NegZ =:= PosZ, map_size(M)}.
  ```
- **Observed OTP 29.2 Result**: `{true, false, 2}`.
- **Classification**: **CONFIRMED MATCH / MODEL-FIDELITY CHECK**.
  - *Model-fidelity caveat*: `BeamTerm.antt` models term-kind rank ordering (`beam_rank_chain`) and primary tag round-tripping, abstracting away IEEE-754 signed-zero bit payloads (`-0.0` vs `+0.0`). In the executable Rattle VM (`crates/beam_vm/src/softfloat.rt` + `term.rt`), floats are stored as raw `u64` IEEE-754 bit patterns so `=:=` can distinguish `-0.0` (`0x8000000000000000`) from `+0.0` (`0x0000000000000000`) while `==` treats them as equal.

---

## Audit Entry 003 — ETS `ordered_set` vs `set` Numeric Key Equality (`1` vs `1.0`) (`crates/beam_vm/src/ets.rt` ↔ `erl_db_tree.c`, `erl_db_hash.c`)

- **Date**: 2026-12-18
- **Concretized Reproducer (run on Erlang/OTP 29.2)**:
  ```erlang
  TO = ets:new(ord_eq, [ordered_set]), ets:insert(TO, {1, int}), ets:insert(TO, {1.0, flt}),
  TS = ets:new(set_eq, [set]), ets:insert(TS, {1, int}), ets:insert(TS, {1.0, flt}),
  {ets:tab2list(TO), lists:sort(ets:tab2list(TS))}.
  ```
- **Observed OTP 29.2 Result**: `{[{1.0, flt}], [{1.0, flt}, {1, int}]}`.
- **Classification**: **CONFIRMED MATCH**. Rattle `ets.rt` matches OTP 29.2 (`term_eq_arith` for `OrderedSet`, `term_eq_exact` for `Set`/`Bag`/`DuplicateBag`).

---

## Audit Entry 004 — Strengthened ETS Split `(visible, mem_allocated)` Visibility vs Fixation Refcount (`BeamDist.antt` ↔ `erts/emulator/beam/erl_db.c`)

- **Date**: 2026-12-20
- **AnTT Model**: `antt/src/BeamDist.antt` (`EtsSplitState`: `ets_split_delete_hides_immediately`, `ets_split_delete_keeps_mem_while_fixed`, `ets_split_last_unfix_frees`, `ets_split_deleted_blocks_new_fix`)
- **OTP C Source**: `erts/emulator/beam/erl_db.c` (`db_fixtable_hash`, `ets_delete_1`, `free_fixations`)
- **Concretized Reproducer (run on Erlang/OTP 29.2)**:
  ```erlang
  T = ets:new(audit4, [set]),
  ets:insert(T, [{a, 1}, {b, 2}]),
  true = ets:safe_fixtable(T, true),
  Before = is_tuple(ets:info(T, safe_fixed)),
  true = ets:delete(T),
  AfterInfo = ets:info(T, size),
  RefixAfterDel = try ets:safe_fixtable(T, true) catch error:badarg -> badarg end,
  {Before, AfterInfo, RefixAfterDel}.
  ```
- **Observed OTP 29.2 Result**: `{true, undefined, badarg}`.
- **Classification**: **CONFIRMED MATCH (Resolves Audit Entry 001 Caveat)**.
  - Splitting `EtsSplitState` into `(visible, mem_allocated, fix_refcount)` closes the missed-bug gap noted in Audit Entry 001: AnTT now proves BOTH that `ets:delete/1` revokes external visibility immediately (`ets:info/2 -> undefined`, subsequent `safe_fixtable -> badarg`) AND that internal table memory remains allocated until `fix_refcount == 0`.

---

## Audit Entry 005 — BEAM Compiler Signed Bit-Segment Polarity & Stack-Frame Tail-Call Depth (`BeamCompiler.antt` + `compiler.rt` ↔ `erts/emulator/beam/beam_emu.c`, `beam_load.c`)

- **Date**: 2026-12-20
- **AnTT Model & Compiler**: `antt/src/BeamCompiler.antt` (`compact_tag_roundtrip`, `compact_val_roundtrip`, `frame_alloc_dealloc_balance`, `tail_call_iter_constant`, `align4_divides_4`, `closure_arity_roundtrip`) + `crates/beam_vm/src/compiler.rt`
- **OTP C Source**: `erts/emulator/beam/beam_emu.c` (`is_ge`, `call_last`), `beam_load.c`, `beam_validator.erl`
- **Concretized Reproducer (run on Erlang/OTP 29.2 & cross-compiled via `beam_vm -compile`)**:
  ```erlang
  <<A:16/signed-big, B:16/signed-big, C:16/signed-big, D:16/signed-big>> =
      <<16#8000:16/big, 16#FFFF:16/big, 16#0000:16/big, 16#7FFF:16/big>>,
  {A, B, C, D}.
  ```
- **Observed OTP 29.2 Result**: `{-32768, -1, 0, 32767}` (and `scripts/test_phase_n_otp_app_compile.sh` cross-validated Rattle-compiled `Delta = -42` & `300` through OTP 29.2 `beam_validator` + JIT `=:=`).
- **Classification**: **CONFIRMED MATCH (Model-guided codegen check)**.
  - Checking BEAM branch polarity during Phase N caught a potential `is_lt(39)` vs `is_ge(40)` polarity inversion in `compiler.rt` before emission: BEAM test instructions jump to `Fail` when the predicate is *false*, so signed sign-extension uses `is_ge(l_keep, y_iv, 1 << (bits - 1))`.

---

---

## Audit Entry 006 — Machine-Checked Single-Process Syscall Boundary (`os:cmd/1,2`, `heart`, `slave` ↔ `rattle/bootstrap/proof/src/Theorem.antt`)

- **Date**: 2026-12-20
- **AnTT / Rattle Proof Boundary**: `rattle/rattle/bootstrap/proof/src/Theorem.antt`, `rattle/rattle/logic/linux/calls/src/Calls.antt:552-558`, `rattle/rattle/compiler/backend/refinement/linux/lemmas/Follows/Dispatch.antt:336-346,488-495`, `Signals/Masked.antt:265`, `Refusals.antt:73-74`
- **OTP C Source**: `erts/emulator/sys/unix/sys.c` (`spawn_init`, `fork`/`execve`/`waitpid`), `erts/etc/common/heart.c`, `lib/kernel/src/os.erl`, `lib/kernel/src/heart.erl`, `lib/stdlib/src/slave.erl`
- **Formal Proof Evidence**: See [`bugs/RATTLE_SYSCALL_BOUNDARY_PROOF.md`](RATTLE_SYSCALL_BOUNDARY_PROOF.md) for the exact upstream AnTT proof clauses and live `antt check Theorem.antt` rejection (`5 admitted, 2 rejected` on `Dispatch.antt:495` `row_is_routed` when `fork`/`execve`/`wait4`/`kill` are added to `Rows.antt`).
- **Differential Parity Verification (run on Erlang/OTP 29.2 vs Rattle BEAM `NO-OTP-BEAM`)**:
  - `beam_tests/phase_p_four_corners_native.erl` (`test_os_all_non_fork_exports/0`, `test_heart_prestart_parity/0`, `test_slave_non_fork_parity/0`) verifies 100% `=:=` parity on all non-fork/exec exports (`os` 20/22 exports incl. strict 10-signal `os:set_signal/2` validation; `heart` all 9 pre-start `badarg` APIs + export table; `slave` all 6 undistributed `exit:not_alive` APIs + `pseudo/1,2` + `stop/1` + export table).
  - `os:cmd/1,2` returns honest `{error, enotsup}` (never fakes shell execution).
- **Classification**: **PROVEN TOOLCHAIN BOUNDARY (Not an upstream OTP bug; stays local)**.

---

## Audit Entry 007 — `PROT_EXEC` / Static-ELF Boundary & Real ELF64 `.so` Parity (`erl_ddll` ↔ `erts/emulator/beam/erl_bif_ddll.c`, `Clauses.antt:162`)

- **Date**: 2026-12-20
- **AnTT / Rattle Proof Boundary**: `rattle/rattle/logic/linux/calls/src/Calls.antt:534-540` (`mmap`/`mprotect` excluded), `rattle/rattle/compiler/backend/refinement/linux/lemmas/Follows/Clauses.antt:162` (`PROT_EXEC` explicitly refused), static freestanding ELF64 output (`PT_LOAD` only, no `PT_INTERP`/`PT_DYNAMIC`/glibc/ERTS C ABI). See [`bugs/RATTLE_SYSCALL_BOUNDARY_PROOF.md`](RATTLE_SYSCALL_BOUNDARY_PROOF.md).
- **OTP C Source**: `erts/emulator/beam/erl_bif_ddll.c`, `erts/emulator/sys/unix/erl_unix_sys_ddll.c` (`dlopen`/`dlsym`), `lib/kernel/src/erl_ddll.erl`
- **Concretized Reproducer (run on Erlang/OTP 29.2 vs Rattle BEAM `NO-OTP-BEAM` via `scripts/test_phase_p_four_corners.sh`)**:
  - Compiles a real host ELF64 shared object `bad_no_init.so` (`gcc -shared -fPIC`) without `driver_init`, verifies `erl_ddll:load("/tmp/rattle_p_so", "bad_no_init") =:= {error, no_driver_init}` on BOTH OTP 29.2 and Rattle BEAM, plus exact `=:=` parity on `start/0`, `stop/0`, `loaded_drivers/0`, `info/0,1,2`, `try_load/3`, `try_unload/2`, `unload/1`, all 10 `format_error/1` strings + 2 `badarg` cases, immediate `'DOWN'`/`'UP'` `monitor/2`, `demonitor/1 -> true`, and exact export count `20`.
- **Classification**: **PROVEN TOOLCHAIN BOUNDARY + CONFIRMED FULL NON-DLOPEN PARITY (Not an upstream OTP bug; stays local)**.

---

## Audit Entry 008 — Real Upstream OTP 29.2 VM Crash: `beam_validator` & `beam_load` Accept `{put_tuple2, Dst, {list, []}}` (JIT Heap Corruption + OOM/SIGSEGV)

- **Date**: 2026-12-20
- **Discovery Source**: Rattle BEAM compiler (`crates/beam_vm/src/compiler.rt`) compiling unmodified `WhatsApp/waraft/src/wa_raft_server.erl` (`?NOTIFY_TERM` empty tuple `{}`), cross-tested on real Erlang/OTP 29.2 (`erts-17.1.3`)
- **OTP C / Erlang Sources**: `lib/compiler/src/beam_validator.erl`, `erts/emulator/beam/beam_load.c`, `erts/emulator/beam/jit/*/instr_common.cpp` (`emit_put_tuple2`)
- **Full Local Report & Minimal Reproducer**: [`bugs/OTP_29_2_PUT_TUPLE2_EMPTY_LIST_CRASH.md`](OTP_29_2_PUT_TUPLE2_EMPTY_LIST_CRASH.md) (**STRICTLY LOCAL — NOT REPORTED UPSTREAM**)
- **Observed OTP 29.2 Result (Pure OTP `from_asm`, Zero Rattle)**:
  - `beam_validator:validate(Asm, strong)` -> `ok`
  - `compile:forms(Asm, [from_asm, binary])` -> `{ok, put_tuple2_zero_repro, <<372 bytes>>}`
  - `code:load_binary/3` -> `{module, put_tuple2_zero_repro}` (JIT-compiled with zero error)
  - Calling `put_tuple2_zero_repro:mk()` -> **`eheap_alloc: Cannot allocate 30816610217768 bytes of memory (of type "heap_frag")`** (exit 1; `SIGSEGV` / exit 139 when sent across processes).
- **Classification**: **CONFIRMED UPSTREAM ERLANG/OTP 29.2 BUG (Validator/Loader Soundness + JIT Memory Corruption — Kept Strictly Local Per User Order)**.
  - Also fixed in `crates/beam_vm/src/compiler.rt` (`compile_expr` + `compile_guard_val`) to emit `{move, {literal, {}}, Dst}` matching `erlc`.

---

*Summary: 1 confirmed upstream Erlang/OTP 29.2 bug reproduced locally (Audit Entry 008 — NOT reported upstream, awaiting user review); 8 model-fidelity & formal-boundary cross-checks executed against live Erlang/OTP 29.2 (kept strictly local in `bugs/`).*
