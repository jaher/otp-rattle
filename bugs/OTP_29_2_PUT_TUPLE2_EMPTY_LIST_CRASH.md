# LOCAL BUG REPORT — Erlang/OTP 29.2 (`erts-17.1.3`) `beam_validator` + `beam_load` + JIT Crash on `{put_tuple2, Dst, {list, []}}`

> **STRICTLY LOCAL — DO NOT REPORT UPSTREAM.**
> Per user instruction (*"Don't report anything to otp, I want to check it first"*), this report and reproducer are stored strictly locally in `bugs/` for the user's personal review only. Do NOT file an upstream Erlang/OTP issue, PR, or forum post without explicit user go-ahead.

---

## Summary

In **Erlang/OTP 29.2 (`erts-17.1.3`, 64-bit JIT / `beamasm`)**:
1. `beam_validator:validate/2` (even in `strong` mode) accepts `{put_tuple2, {x, 0}, {list, []}}` (0-element tuple construction via `put_tuple2`, opcode `164`).
2. `compile:forms/2` (`from_asm`) and the C BEAM loader (`erts/emulator/beam/beam_load.c`) + JIT (`beamasm` `emit_put_tuple2`) load and JIT-compile the resulting 372-byte `.beam` without rejecting an empty element list.
3. Executing `put_tuple2` with 0 elements produces a corrupt heap term (wild arity/header word), crashing the entire BEAM VM with an absurd `eheap_alloc` OOM (e.g., `30 TB` / `2.3 EB` `heap_frag`) or `SIGSEGV` when the returned term is inspected, formatted, or sent across processes.

## Discovery Context (Counterexample-to-Upstream-Reproducer Loop)

Discovered during Phase R while cross-testing our pure-Rattle BEAM compiler (`crates/beam_vm/src/compiler.rt`) on unmodified `WhatsApp/waraft/src/wa_raft_server.erl` (which constructs `{procedure, notify_term, {}}` containing an empty tuple `{}`).
- Real `erlc` always lowers `{}` to `{move, {literal, {}}, Dst}`, never `{put_tuple2, Dst, {list, []}}`.
- Our compiler initially emitted `{test_heap, 1, 0}` + `{put_tuple2, {x, 0}, {list, []}}`.
- All 24/24 Rattle-compiled `wa_raft` `.beam` modules passed OTP 29.2 `code:ensure_loaded/1` (C loader + `beamasm` JIT) cleanly, and single-node Raft passed — but 3-VM distributed Raft triggered a stale-term `notify_term` RPC containing `{}`, which crashed real OTP 29.2 with `eheap_alloc: Cannot allocate 2305843009213695792 bytes (of type "heap_frag")` + `SIGSEGV`.

## Minimal Standalone Reproducer (Pure Erlang/OTP 29.2, Zero Rattle)

Run in a clean temporary directory against unmodified Erlang/OTP 29.2 (`erts-17.1.3`):

```erlang
erl -noshell -eval '
  Asm = {put_tuple2_zero_repro,
         [{mk, 0}],
         [],
         #{},
         [{function, mk, 0, 2,
           [{label, 1},
            {func_info, {atom, put_tuple2_zero_repro}, {atom, mk}, 0},
            {label, 2},
            {test_heap, 1, 0},
            {put_tuple2, {x, 0}, {list, []}},
            return]}],
         3},
  io:format("beam_validator=~p~n", [beam_validator:validate(Asm, strong)]),
  {ok, Mod, Bin} = compile:forms(Asm, [from_asm, binary, return_errors]),
  io:format("compiled binary size=~p~n", [byte_size(Bin)]),
  {module, Mod} = code:load_binary(Mod, "put_tuple2_zero_repro.beam", Bin),
  T = Mod:mk(),
  io:format("T is_tuple=~p tuple_size=~p~n", [is_tuple(T), tuple_size(T)]),
  halt(0).
'
```

## Observed Behavior on Erlang/OTP 29.2 (`erts-17.1.3` aarch64 JIT)

```text
beam_validator=ok
compiled binary size=372
...
eheap_alloc: Cannot allocate 30816610217768 bytes of memory (of type "heap_frag").
Crash dump is being written to: erl_crash.dump...done
EXIT_CODE=1
```

(When sent to another process via `Pid ! {go, Mod:mk()}`, OTP 29.2 exits with `SIGSEGV` / exit code `139` while dumping `erl_crash.dump` after `eheap_alloc: Cannot allocate 2305843009213694016 bytes`.)

## Expected Behavior

Either:
1. Both `beam_validator` (`lib/compiler/src/beam_validator.erl`) and the C BEAM loader (`erts/emulator/beam/beam_load.c`) should **reject** `{put_tuple2, Dst, {list, []}}` with `length(Elements) == 0` (since empty tuples must use the canonical zero-arity literal `{literal, {}}`), **OR**
2. `beamasm` (`emit_put_tuple2` in `erts/emulator/beam/jit/*/instr_common.cpp`) should safely handle `size == 0` by loading `ZERO_ARITY_TUPLE` instead of writing a corrupt header / uninitialized word.

## Model-Fidelity Caveats

- **Not a false alarm**: Reproduced cleanly with zero Rattle code using OTP 29.2's own `beam_validator:validate(Asm, strong)` (`ok`), `compile:forms(Asm, [from_asm, binary])`, and `code:load_binary/3`.
- **Impact scope**: Does not affect standard `erlc`-compiled Erlang source (which folds `{}` into `{literal, {}}`), but **does** affect any alternative compiler targeting BEAM bytecode, `from_asm` tooling, or untrusted `.beam` loading where `beam_load.c` + `beam_validator` are expected to reject memory-unsafe bytecode.
- **Our Rattle compiler fix**: `crates/beam_vm/src/compiler.rt` now lowers empty `{}` (in both `compile_expr` and `compile_guard_val`) to `{move, {literal, {}}, Dst}` so Rattle-compiled `.beam` files never emit `{put_tuple2, Dst, {list, []}}`.
