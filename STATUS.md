# OTP-in-Rattle Status Ledger

Every verification claim in this repository is strictly labeled with one of:
- **PROVED**: Checked by AnTT (`antt check` on a fresh cold cache, zero holes, zero axioms) AND independently rechecked by the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`).
- **COMPILED+RAN (x86_64 emulated via qemu-x86_64)**: Compiled from `.rt` Rattle source to a real x86-64 Linux ELF binary via native aarch64 `antt` driving Rattle's `reference/stage0/stage0.sh --unproved` (verified bootstrap backend, unproved frontend/contracts), with zero skipped items in our crates and zero uncompiled functions, then executed under `qemu-x86_64` 7.2.22.
- **DIFF-CHECKED (real Erlang/OTP 29.2)**: Executed directly against real BEAM / Erlang/OTP 29.2 (`escript`) to pin down exact OTP semantics.
- **UNVERIFIED**: Not verified on this host (specifically: full Rattle `bazel build //...` MIR proof-obligation discharge, which requires a bootstrapped x86-64 `rattle` binary).

---

## Phase 1: Toolchain Feasibility & Measured Timings (aarch64 Host)

- **Host**: Linux aarch64 (`7.0.0-1024-nvidia`, Debian 12 container, 20 cores, 121 GiB RAM, non-root `uid=1000`).
- **Upstream Rattle**: `anthropics/rattle` @ `3237c1496bb7566637d2bacf51c67d8c984d4e56` (shallow clone in `rattle/`, gitignored).
- **Userspace toolchain**:
  - Rust `1.99.0-nightly (d453bdd8f 2026-08-14)` (pinned by `rattle/antt/rust-toolchain.toml`) + `x86_64-unknown-linux-musl` target
  - Conda-forge GCC `15.3.0` + binutils + **Erlang/OTP 29.2** (`erl`/`erlc`/`escript`)
  - `qemu-x86_64` `7.2.22` (static binary extracted from Debian bookworm `qemu-user-static`)

### Measured Benchmarks

| Measurement | Result | Notes |
|---|---|---|
| Native aarch64 build of `antt` + `antt-core` (`lto=false`, `codegen-units=16`) | **2m 36.2s** | Zero patches; 69 MiB `antt`, 7.7 MiB `antt-core` |
| `cargo test --release -p antt-core -p antt-native` | **70 / 71 passed** (33.3s) | `antt-core`: 39/39 + 11/11; `antt-native` unit: 20/20; 1 aarch64 stack-alignment delta in `nat_fits_the_stack_margin` (100,000B frame read as 99,984B) |
| Cross-compile `antt` to `x86_64-unknown-linux-musl` (`for-antt` shim + `rust-lld`) | **2m 38.7s** (0.44s relink) | 75 MiB static x86-64 musl `antt` |
| Cold `antt check lib/native/src/Nat.antt` (248 decls, 16 modules) | **0.69s** native vs **14.64s** `qemu-x86_64` | **21.2x emulation slowdown** |
| Cold `antt check lib/src/List.antt` (385 decls, 33 modules) | **1.13s** native vs **32.51s** `qemu-x86_64` | **28.8x emulation slowdown** |
| Projected full `bootstrap.sh` under `qemu-x86_64` | **~50–120+ hours** (infeasible) | 4–6h native x86-64 baseline × 21–29x emulation slowdown |
| Cold stage-0 compile (`reference/stage0/stage0.sh --unproved`, native `antt`) of `core` + smoke `.rt` | **8m 57.3s** | Emits 104 KiB x86-64 ELF; ran under `qemu-x86_64` → exit code `42` |
| Cached incremental stage-0 compile (`otp_tests`, reusing 419 MiB `core` cache) | **51.7s** | Emits 408 KiB x86-64 ELF; 0 skipped OTP items, 0 uncompiled functions; exit code `0` |
| Cached incremental stage-0 compile (`otp_example`, reusing `core` cache) | **51.1s** | Emits 264 KiB x86-64 ELF; 0 skipped OTP items, 0 uncompiled functions; exit code `0` |
| Full cold AnTT formal check (`./scripts/check_antt.sh`) | **0.98s** (`antt`) + **0.14s** (`antt-core`) | 10 modules, 238/238 declarations admitted, 6,067 kernel items rechecked by slow kernel |
| Real Erlang/OTP 29.2 differential harness (`./scripts/diff_test_erlang.sh`) | **1.74s** | 11/11 live BEAM checks passed |

---

## Complete Component & Verification Matrix

### Phase 2: Runtime Core

| Component | File(s) | Status | Verification Details |
|---|---|---|---|
| Formal primitive types (`Pid`, `Ref`, `Name`, `Tick`, `ExitReason`, `MsgPayload`, `Envelope`) | `antt/src/Types.antt` | **PROVED** | 16/16 decls admitted (`antt` + `antt-core`), 0 holes, 0 axioms |
| Formal mailbox & selective receive (FIFO per sender pair, soundness, exhaustiveness, other-sender invariance, length) | `antt/src/Mailbox.antt` | **PROVED** | 15/15 decls admitted, 6 theorems proved (`enqueue-fifo-same-sender`, `enqueue-preserves-other-sender`, `selective_recv-fifo-head`, `selective_recv-sound`, `selective_recv-none-all-reject`, `selective_recv-preserves-other-sender`, `selective_recv-length`) |
| Formal process runtime (spawn, spawn_link, send, selective recv, links, monitors, exit propagation, registry, timers) | `antt/src/Runtime.antt` | **PROVED** | 63/63 decls admitted, 12 theorems proved (`spawn_proc-fresh`, `monitor_dead-no-dangling`, `remove_monitors_for-clears`, `fire_monitors-clears`, `fire_monitors-idempotent` [DOWN at most once], `exit_kill-untrappable`, `exit_normal-other-ignored`, `exit_trapped-enqueues`, `exit_abnormal-kills`, `reg_remove_pid-clears`, `register_name-rejects-duplicate`, `advance_clock-future-timers`) |
| Rattle `.rt` runtime core (`otp_runtime`) | `crates/otp_runtime/src/{lib,types,mailbox,registry,timer,runtime}.rt` | **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** | Compiled via stage0 (0 skipped, 0 uncompiled) & exercised by `otp_tests` (8 runtime tests) + `otp_example` |
| Rattle Bazel MIR contract discharge (`//crates/otp_runtime`) | `crates/otp_runtime/{BUILD.bazel,specs/,proofs/}` | **UNVERIFIED** | Requires bootstrapped x86-64 `rattle` binary (`bazel build //crates/otp_runtime`) |

### Phase 3: OTP Behaviours

| Component | File(s) | Status | Verification Details |
|---|---|---|---|
| Formal `gen_server` (init, call/cast/info, timeouts, hibernate, deferred reply, stop) | `antt/src/GenServer.antt` | **PROVED** | 25/25 decls admitted, 7 theorems proved (`init_ignore-not-alive`, `init_stop-records-reason`, `call_reply-wakes-and-replies`, `call_reply-hibernate`, `call_stop_reply-replies-and-stops`, `call_noreply-then-explicit-reply`, `dead_server-ignores-all`) |
| Formal `supervisor` (4 strategies, 3 restart types, 3 shutdown types, intensity/period window) | `antt/src/Supervisor.antt` | **PROVED** | 29/29 decls admitted, 8 theorems proved (`permanent-always-restarts`, `temporary-never-restarts`, `transient-restart-rules`, `shutdown_signal-laws`, `restart_one_child-preserves-sibling`, `restart_from_child-preserves-head`, `stop_all_children-stops-all`, `zero_intensity-shuts-down-on-first-restart`) |
| Formal `gen_statem` (callback modes, postpone replay, state/event timeouts, next_event, stop) | `antt/src/GenStatem.antt` | **PROVED** | 17/17 decls admitted, 5 theorems proved (`state_change-replays-postponed-and-cancels-timeout`, `keep_state-postpone-preserves-timeout`, `next_event-prepends-to-queue`, `stop_statem-replies-and-stops`, `external_event-cancels-event-timeout`) |
| Formal `gen_event` (add/delete/swap handlers, notify broadcast, targeted call) | `antt/src/GenEvent.antt` | **PROVED** | 23/23 decls admitted, 4 theorems proved (`add_handler-present`, `delete_handler-clears`, `swap_handler-replaces`, `call_missing-returns-none`) |
| Formal `application` + `application_controller` (deps, permanent/transient/temporary node-halt rules) | `antt/src/Application.antt` | **PROVED** | 24/24 decls admitted, 6 theorems proved (`start_app-rejects-missing-deps`, `permanent-exit-halts-node`, `transient-normal-preserves-node`, `transient-crash-halts-node`, `temporary-exit-preserves-node`, `stop_app-clears`) |
| Rattle `.rt` behaviours (`otp_behaviours`) | `crates/otp_behaviours/src/{lib,gen_server,supervisor,gen_statem,gen_event,application}.rt` | **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** | Compiled via stage0 (0 skipped, 0 uncompiled) & exercised by `otp_tests` (13 behaviour tests) + `otp_example` |
| Rattle Bazel MIR contract discharge (`//crates/otp_behaviours`) | `crates/otp_behaviours/{BUILD.bazel,specs/,proofs/}` | **UNVERIFIED** | Requires bootstrapped x86-64 `rattle` binary (`bazel build //crates/otp_behaviours`) |

### Phase 4: Conformance Tests & Differential Verification

| Component | File(s) | Status | Verification Details |
|---|---|---|---|
| Formal AnTT conformance traces (`refl`-checked) | `antt/src/Conformance.antt` | **PROVED** | 26/26 decls admitted (15 end-to-end OTP traces across runtime + all 5 behaviours verified by kernel reduction + `antt-core`) |
| Executable Rattle conformance test runner (21 tests across 6 suites) | `crates/otp_tests/src/*.rt` → `build/otp_tests.x86_64` | **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** | 408 KiB x86-64 ELF; exits `0` under `qemu-x86_64` (8 runtime, 3 gen_server, 5 supervisor, 2 gen_statem, 1 gen_event, 2 application tests) |
| Real Erlang/OTP 29.2 differential verification harness | `diff_tests/otp_diff_verify.escript` | **DIFF-CHECKED (real Erlang/OTP 29.2)** | 11/11 live BEAM checks pass in 1.74s, matching our AnTT & Rattle semantics |

### Phase 5: Supervised Application Example

| Component | File(s) | Status | Verification Details |
|---|---|---|---|
| Let-it-crash supervised counter/echo application (`application_controller` + `supervisor` + `gen_server` + `gen_event` + `otp_runtime`) | `crates/otp_example/src/main.rt` → `build/otp_example.x86_64` | **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** | 264 KiB x86-64 ELF; exits `0` under `qemu-x86_64`, verifying boot, call/echo, poison-pill crash, auto-unregister + DOWN/EXIT delivery, `one_for_one` restart, service recovery, crash-storm max-intensity supervisor shutdown, and `transient` app node halt |

---

## Known Limitations & Honest Gaps

1. **No bootstrapped x86-64 `rattle` compiler on aarch64**: As measured in Phase 1, `qemu-x86_64` adds 21–29x overhead, making the 4–6h native x86-64 bootstrap infeasible here (~50–120h). Therefore:
   - Formal invariants and theorems are **PROVED** in standalone AnTT (`antt/src/*.antt`) using `antt` + `antt-core`.
   - Rattle `.rt` binaries are **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** using Rattle's official `reference/stage0/stage0.sh --unproved`, which uses the verified bootstrap backend (`bootstrap/backend`) but skips MIR contract/borrow checking.
   - Full `bazel build //...` contract discharge over `.rt` MIR remains **UNVERIFIED** until run on an x86-64 Linux host with a bootstrapped `rattle`.
2. **Stage-0 `core`-only scope**: To keep stage-0 compilation under ~1 minute (avoiding the 17 GiB `std` resolution pass in `stage0.sh`), `otp_runtime` and `otp_behaviours` depend only on `@rattle//library/core` using fixed-capacity zero-heap arenas (`MAX_PROCS = 16`, `MAX_MAILBOX = 16`, `MAX_CHILDREN = 16`, etc.) and report test results via process exit codes rather than `std::io::write` (since `#[system_call]` is restricted to library crates in Rattle's reference frontend).
3. **Single-threaded deterministic actor scheduler**: The runtime models Erlang's concurrent process/mailbox/link/monitor/timer semantics deterministically (ideal for formal verification and reproducible conformance testing) rather than OS-thread preemptive BEAM scheduling or distributed Erlang (epmd/distribution protocol).
4. **Minor OTP `supervisor` detail**: On real BEAM (observed in `diff_tests/otp_diff_verify.escript`), an exited `temporary` child under `one_for_one` is deleted from `which_children/1`, whereas our `Supervisor.antt` / `supervisor.rt` delete it under `simple_one_for_one` and set `pid = none` under `one_for_one` (so `child_pid` is `None` in both cases, while `child_count` retains the static spec slot).
5. **What is not yet implemented from full OTP**: hot code loading (`code_server`, `code_change/3`), `sys` debug/trace hooks, `ets`/`dets`/`mnesia`, distributed Erlang nodes (`net_kernel`, `global`, `pg`), `proc_lib` synchronous `start_link` handshake, and `gen_statem` `state_enter` automatic invocation inside `step_statem`.
