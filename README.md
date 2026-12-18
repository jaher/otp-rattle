# otp-rattle — Erlang/OTP Core & Behaviours in Rattle + AnTT

A phased implementation of a core subset of Erlang/OTP's actor runtime and behaviours written in [Rattle](https://github.com/anthropics/rattle) (`.rt`) and formally specified & proved in **AnTT** (`.antt`, Cartesian cubical type theory proof assistant).

**Scope:** this is the OTP core (runtime + gen_server/supervisor/gen_statem/gen_event/application), not full OTP: no distributed Erlang, hot code loading, ets/dets/mnesia, sys tracing, or proc_lib handshake. The AnTT models are **PROVED**; the Rattle `.rt` code is **COMPILED+RAN** via stage0 `--unproved` under qemu-x86_64, and full Bazel MIR contract discharge is **UNVERIFIED** (needs a bootstrapped x86-64 rattle). The runtime is a single-threaded deterministic scheduler with fixed-capacity arenas (16 processes/mailbox entries/children) and `u64` message payloads/state. See STATUS.md "Known Limitations".

See [STATUS.md](STATUS.md) for the complete verification ledger labeling every component **PROVED**, **COMPILED+RAN (x86_64 emulated via qemu-x86_64)**, or **UNVERIFIED**.

## Architecture

| Layer | Formal AnTT Model & Proofs (**PROVED**) | Executable Rattle `.rt` Implementation (**COMPILED+RAN**) |
|---|---|---|
| Runtime Core | `antt/src/{Types,Mailbox,Runtime}.antt` | `crates/otp_runtime/src/{types,mailbox,registry,timer,runtime}.rt` |
| `gen_server` | `antt/src/GenServer.antt` | `crates/otp_behaviours/src/gen_server.rt` |
| `supervisor` | `antt/src/Supervisor.antt` | `crates/otp_behaviours/src/supervisor.rt` |
| `gen_statem` | `antt/src/GenStatem.antt` | `crates/otp_behaviours/src/gen_statem.rt` |
| `gen_event` | `antt/src/GenEvent.antt` | `crates/otp_behaviours/src/gen_event.rt` |
| `application` | `antt/src/Application.antt` | `crates/otp_behaviours/src/application.rt` |
| Conformance Suite | `antt/src/Conformance.antt` | `crates/otp_tests/src/*.rt` + `diff_tests/otp_diff_verify.escript` |
| Let-It-Crash Example | — | `crates/otp_example/src/main.rt` |

## What Is Implemented

- **Runtime Core (`otp_runtime`)**: isolated actor processes (`Pid`, `Ref`, `Name`, `Tick`), arrival-order mailboxes with selective receive and per-sender FIFO preservation, `spawn`, `spawn_link`, `send`, `recv_selective`, `process_flag(trap_exit, Bool)`, bidirectional `link`/`unlink`, `monitor`/`demonitor` with immediate `noproc` DOWN on dead targets and at-most-once DOWN delivery, exit-signal propagation (including untrappable `kill` -> `killed` conversion), unique process registry with auto-unregister on exit, and logical-clock timers (`start_timer`, `cancel_timer`, `advance_clock`).
- **Behaviours (`otp_behaviours`)**:
  - `gen_server`: `init` (`Ok`/`Ignore`/`Stop`), `handle_call` (`Reply`/`NoReply`/`StopReply`/`Stop`), `handle_cast`, `handle_info`, timeouts, hibernation & wakeup, explicit deferred `gen_server:reply/2`.
  - `supervisor`: `OneForOne`, `OneForAll`, `RestForOne`, `SimpleOneForOne`; `Permanent` / `Transient` / `Temporary` restart policies; `BrutalKill` / `Timeout` / `Infinity` shutdown signals; sliding-window restart intensity/period enforcement; reverse-order child shutdown.
  - `gen_statem`: `StateFunctions` & `HandleEventFunction` modes, `NextState` / `KeepState` / `KeepStateAndData` / `RepeatState` / `Stop`, `Postpone` with FIFO replay on state change, `StateTimeout` auto-cancellation on state change, `EventTimeout` auto-cancellation on external events, `NextEvent` priority insertion, `Reply`, `Hibernate`.
  - `gen_event`: dynamic handler manager (`add_handler`, `delete_handler`, `swap_handler`, `notify` broadcast with auto-remove, targeted `call_handler`).
  - `application` & `application_controller`: `load_app`, `start_app` dependency verification, `stop_app`, and `Permanent` / `Transient` / `Temporary` node-halt semantics.

## Reproducing Verification

### 1. Clone Upstream Rattle (pinned commit)
```sh
git clone --depth 1 https://github.com/anthropics/rattle.git rattle
# Verified against commit 3237c1496bb7566637d2bacf51c67d8c984d4e56
```

### 2. Verify All AnTT Formal Models & Theorems (works natively on aarch64 or x86-64)
```sh
(cd rattle/antt && cargo build --release -p antt -p antt-core \
  --config profile.release.lto=false --config profile.release.codegen-units=16)
./scripts/check_antt.sh
```
This runs `antt check` on a fresh cold cache (zero holes, zero axioms) and independently rechecks all 6,067 elaborated kernel items with the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`).

### 3. Compile & Run Rattle `.rt` Binaries via Stage-0 Compiler (aarch64 + `qemu-x86_64`, or native x86-64)
```sh
./scripts/compile_stage0.sh otp_tests    # compiles to x86-64 ELF and runs 21 conformance tests
./scripts/compile_stage0.sh otp_example  # compiles and runs end-to-end let-it-crash app
```
(On native x86-64 Linux, set `QEMU=""` to execute the generated x86-64 ELF binaries natively.)

### 4. Differential Verification Against Real Erlang/OTP
```sh
./scripts/diff_test_erlang.sh
```

### 5. Full Rattle MIR Contract Verification (x86-64 Linux with AVX2, 32 GiB RAM)
On an x86-64 Linux host, bootstrap the full Rattle compiler once (4–6 hours on 12 cores) and run Bazel:
```sh
(cd rattle/antt && rustup target add x86_64-unknown-linux-musl)
(cd rattle/rattle && ./bootstrap.sh)
bazel build //...
bazel run //crates/otp_tests:otp_tests
bazel run //crates/otp_example:otp_example
```

## License

Apache-2.0 (see [LICENSE](LICENSE)), matching upstream Rattle and Erlang/OTP.
