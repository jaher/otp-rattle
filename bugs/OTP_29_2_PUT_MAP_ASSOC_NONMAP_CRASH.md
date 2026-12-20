# LOCAL-ONLY FINDING (DO NOT REPORT UPSTREAM WITHOUT USER REVIEW)

**Status:** Local finding in `bugs/` only — NOT reported to Erlang/OTP per user policy.
**Target Tested:** Stock Erlang/OTP 29.2 (ERTS 17.x, BEAM JIT on Linux aarch64)
**Discovered By:** Phase W Adversarial Differential Suite (`beam_tests/phase_w_adversarial_native.erl` compiled purely by Rattle `beam_vm -compile` and executed on stock OTP 29.2).

## Summary

Stock Erlang/OTP 29.2's `.beam` loader (`beam_load` / `beam_jit_validate`) accepts a `put_map_assoc` instruction (opcode 154) with `Fail = {f, 0}` whose source register is NOT proven to hold a map (e.g., an atom `not_a_map` in `{y, 2}`). When executed, the OTP 29.2 BEAM JIT / runtime does not raise `{badmap, not_a_map}` — instead it dereferences the tagged atom word as a boxed map pointer and aborts the entire BEAM OS process with `SIGABRT` (`rc = -6`):

```
bad primary tag 0x00000000000a170b
Crash dump is being written to: erl_crash.dump...done
```

## Minimal BEAM Bytecode Reproducer

Erlang source:
```erlang
-module(t_badmap).
-export([f/1]).
f(X) -> X#{a => 1}.
```

Standard `erlc` emits an explicit `{test, is_map, {f, 3}, [{x, 0}]}` guard before `{put_map_assoc, {f, 0}, ...}`.
However, a `.beam` module omitting that `is_map` test:
```erlang
{function, f, 1, 1,
 [{label, 3},
  {func_info, {atom, t_badmap}, {atom, f}, 1},
  {label, 1},
  {allocate, 5, 1},
  {init_yregs, {list, [{y,0},{y,1},{y,2},{y,3},{y,4}]}},
  {move, {x,0}, {y,2}},
  {move, {atom, a}, {y,3}},
  {move, {integer, 1}, {y,4}},
  {put_map_assoc, {f, 0}, {y,2}, {y,2}, 0, {list, [{y,3}, {y,4}]}},
  {move, {y,2}, {x,0}},
  {deallocate, 5},
  return]}
```
loads cleanly via `code:load_binary/3` / `code:ensure_loaded/1` in stock OTP 29.2, and calling `t_badmap:f(not_a_map)` immediately terminates the BEAM emulator with `SIGABRT` (`bad primary tag`).

## Model-Fidelity Caveat

- `erlc` always emits `is_map` (and `beam_validator` in the compiler checks this during `compile:file/2`), so normal Erlang code compiled with `erlc` cannot trigger this crash.
- However, the C BEAM loader (`erts/emulator/beam/beam_load.c` / `jit/arm/instr_map.cpp`) accepts untrusted/third-party `.beam` bytecode with `put_map_assoc({f, 0}, Src, ...)` without verifying that `Src` was checked by `is_map` or checking `is_map(Src)` at runtime when `Fail == 0`.
- Our Rattle BEAM VM (`crates/beam_vm/src/vm.rt`) safely checks `HeapObj::Map` at runtime and raises `{badmap, Src}`, and our Rattle compiler (`crates/beam_vm/src/compiler.rt`) was updated in Phase W to emit an explicit `is_map` guard + `{badmap, Base}` raise before `put_map_assoc`/`put_map_exact` to match `erlc` identically on stock OTP 29.2.
