# Local Counterexample & Upstream Reproducer Log (`bugs/`)

> **STRICT POLICY (User Order, 2026-12-18):**
> Do **NOT** file issues, PRs, forum posts, or report any findings upstream to Erlang/OTP or publish externally. Every finding and minimal reproducer stays strictly local in this `bugs/` directory for the user's own audit and decision first.

## Counterexample-to-Reproducer Loop Protocol

This loop runs continuously alongside BEAM VM implementation Phases A–E:

1. **Verbatim / Traceable Mapping**: Every Rattle BEAM module and AnTT invariant cites the corresponding Erlang/OTP C source (`erts/emulator/beam/beam_emu.c`, `erl_gc.c`, `beam_load.c`, `erl_process.c`, `erl_bif_*.c`, `erl_db.c`, `dist.c`, etc.).
2. **AnTT Invariant Families**:
   - Term-tag & pointer safety across Cheney copying GC (`antt/src/BeamTerm.antt`, `antt/src/BeamHeap.antt`)
   - Mailbox FIFO per-sender ordering & selective receive / recv-marker safety (`antt/src/Mailbox.antt`, `antt/src/Runtime.antt`)
   - Scheduler fairness & reduction-budget preemption
   - Two-version code loading & purge / soft-purge safety
   - ETS table lifetime & reference-count / ownership safety
   - Erlang distribution signal ordering
3. **Concretization & Differential Confirmation**:
   - Whenever an AnTT proof attempt produces a genuine counterexample (or our differential suite observes an unexpected edge case), concretize it into a deterministic Erlang reproducer (schedule + messages + opcodes) and run it against real **Erlang/OTP 29.2**.
   - Only record a bug entry here if real BEAM diverges from specification or crashes.
   - Every entry MUST document **model-fidelity caveats**:
     - *False-alarm risk*: whether C BEAM maintains an unformalized precondition/invariant outside our AnTT model.
     - *Missed-bug risk*: whether our AnTT model assumes stronger guarantees than C BEAM enforces.
4. **Out of Model Scope** (unless later ordered): JIT `beamasm` native machine code generation, NIFs, and linked-in C drivers.

## Current Findings

*(None confirmed against real Erlang/OTP 29.2 yet; entries will be added as `bugs/BUG-NNN-<slug>.md` with runnable `.escript`/`.erl` reproducers as the continuous loop runs across Phases A–E.)*
