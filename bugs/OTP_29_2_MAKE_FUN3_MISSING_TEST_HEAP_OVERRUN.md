# Local-Only Counterexample Finding #3: Stock Erlang/OTP 29.2 Loader + JIT Accepts `make_fun3` Without `test_heap` -> Heap/Stack Overrun `SIGABRT`

> **STRICT USER ORDER**: Local-only record for user review. **DO NOT** file upstream Erlang/OTP issues, PRs, or publish externally without explicit user go-ahead.

## Discovery Context (Phase AA — 2026-12-21)

Discovered automatically during Phase AA's pure-Rattle cross-VM differential check of `beam_tests/phase_aa_sched_gc_ets_cascade.erl` (`test_96_worker_4ets_3gc_stress/0` running inside `run_all/0`).

- **Bug in our Rattle compiler (`compiler.rt`, now fixed)**: our compiler emitted `make_fun3` (opcode `171`) with captured free variables without a preceding `test_heap` reserving `ERL_FUN_SIZE + num_free` words.
- **Upstream OTP 29.2 behavior observed**: when stock Erlang/OTP 29.2 loaded that `.beam` file and executed `phase_aa_sched_gc_ets_cascade:run_all/0`, the BEAM loader (`beam_load.c`) accepted the module without error and JIT-compiled `make_fun3` to write directly past `stop` into the process stack, crashing the entire BEAM VM with `SIGABRT` (exit 134):

```text
hend=0x0000e4183d6380c0
stop=0x0000e4183d637a98
htop=0x0000e4183d637ac0
heap=0x0000e4183d6361e8
beam/erl_gc.c, line 816: <0.10.0>: Overrun stack and heap
```

Note `htop - stop = 0x28 = 40 bytes = 5 words` (`ERL_FUN_SIZE` + 3 free variables), overwriting 5 words of the process stack before GC detected `htop > stop` at `beam/erl_gc.c:816`.

## Model-Fidelity Caveat

As in findings #1 and #2, Erlang/OTP's `.beam` loader (`erts/emulator/beam/beam_load.c`) trusts bytecode produced by `erlc` + `beam_validator` and does **not** perform full abstract-interpretation heap-need verification at load time (it assumes `test_heap`/`allocate_heap` was verified at compile time). Therefore this is a **trusted-bytecode-loader safety gap** (untrusted `.beam` files can corrupt the process stack and abort the emulator), not a bug in `erlc` itself.

## Fix in `otp-rattle`

Fixed all three `make_fun3` emission sites in `crates/beam_vm/src/compiler.rt` (anonymous `fun`, recursive `named_fun`, and `named_fun` self-binding prelude) to emit `test_heap(num_free + 6, 0)` immediately before `make_fun3`.
