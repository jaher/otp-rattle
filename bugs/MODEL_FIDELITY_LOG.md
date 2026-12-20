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

*Summary: 0 upstream OTP 29.2 bugs claimed to date; 5 model-fidelity cross-checks executed against live Erlang/OTP 29.2 (kept strictly local in `bugs/`).*
