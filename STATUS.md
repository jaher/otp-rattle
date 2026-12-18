# OTP-in-Rattle Status Ledger

Every verification claim in this repository is labeled strictly with one of:
- **PROVED**: Checked by AnTT (`antt check --no-cache`) and independently rechecked by the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`) with zero holes and zero axioms.
- **COMPILED+RAN (x86_64 emulated via qemu-x86_64)**: Compiled from `.rt` Rattle source to an x86-64 Linux ELF binary via native `antt` running Rattle's `reference/stage0/stage0.sh --unproved` (verified bootstrap backend, unproved frontend/contracts) and executed under `qemu-x86_64` 7.2.22.
- **UNVERIFIED**: Not yet checked/executed on this host (e.g., full Bazel/Rattle `rattle_library` proof obligation discharge, which requires a bootstrapped x86-64 `rattle` binary).

---

## Phase 1: Toolchain Feasibility & Measured Timings (aarch64 Host)

- **Host environment**: Linux aarch64 (`7.0.0-1024-nvidia`, Debian 12 container, 20 cores, 121 GiB RAM, non-root `uid=1000`).
- **Upstream Rattle commit**: `anthropics/rattle` @ `3237c1496bb7566637d2bacf51c67d8c984d4e56` (shallow clone in `rattle/`, gitignored).
- **Local userspace toolchain**:
  - Rust `1.99.0-nightly (d453bdd8f 2026-08-14)` (pinned in `rattle/antt/rust-toolchain.toml`) + `x86_64-unknown-linux-musl` target
  - Conda-forge GCC `15.3.0` + binutils + **Erlang/OTP 29.2** (`erl`/`erlc` for differential testing)
  - `qemu-x86_64` `7.2.22` (static binary extracted from Debian bookworm `qemu-user-static`)

### Measured Benchmarks

| Measurement | Result | Notes |
|---|---|---|
| Native aarch64 build of `antt` + `antt-core` (`lto=false`, `codegen-units=16`) | **2m 36.2s** | Zero patches; produces 69 MiB `antt` and 7.7 MiB `antt-core` |
| `cargo test --release -p antt-core -p antt-native` | **70 / 71 passed** (33.3s) | `antt-core` alone: 39/39, `with_elab`: 11/11, `antt-native` unit: 20/20. 1 aarch64 stack-frame probe delta in `nat_fits_the_stack_margin` (100,000B frame measured as 99,984B due to 16B alignment) |
| Cross-compile `antt` to `x86_64-unknown-linux-musl` (`for-antt` shim + `rust-lld`) | **2m 38.7s** (0.44s relink) | Produces 75 MiB static x86-64 musl `antt` |
| Cold `antt check lib/native/src/Nat.antt` (248 decls, 16 modules) | **0.69s** native vs **14.64s** `qemu-x86_64` | **21.2x emulation slowdown** |
| Cold `antt check lib/src/List.antt` (385 decls, 33 modules) | **1.13s** native vs **32.51s** `qemu-x86_64` | **28.8x emulation slowdown** |
| Full `bootstrap.sh` projection under `qemu-x86_64` | **~50–120+ hours** (infeasible) | Baseline 4–6h on 12 native x86-64 cores × 21–29x emulation overhead |
| Stage-0 compile (`reference/stage0/stage0.sh --unproved`, native `antt`) of `core` + trivial `.rt` binary (`main() -> u8 { 42 }`) | **8m 57.3s** (cold `core` cache) | Emits 104 KiB x86-64 ELF; executed under `qemu-x86_64` → **exit code 42** (**COMPILED+RAN (x86_64 emulated via qemu-x86_64)**). Cached `core` work dir (419 MiB) enables fast incremental `.rt` builds |

### Resulting Verification Strategy
1. **Formal OTP specifications & theorems** in `antt/src/*.antt`: **PROVED** natively on aarch64 with `antt check --no-cache` and independently rechecked by the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`).
2. **Executable Rattle (`.rt`) OTP runtime, behaviours, conformance suite, and supervised example**: **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** using native `antt` + `reference/stage0/stage0.sh --unproved` (using Rattle's verified bootstrap backend) and run under `qemu-x86_64`.
3. **Full Rattle proof-obligation discharge** (`bazel build //...` checking `.rt` `requires`/`ensures` contracts against MIR): **UNVERIFIED** on aarch64 due to the missing bootstrapped x86-64 `rattle` binary; Bazel files (`MODULE.bazel`, `BUILD.bazel`, `specs/`, `proofs/`) are structured so an x86-64 host can run `bazel build //...` unchanged.
4. **Differential verification**: Representative traces compared directly against real **Erlang/OTP 29.2** (`erl`).

---

## Phase 2: Runtime Core

| Component | Path | Status | Verification Evidence |
|---|---|---|---|
| Primitive types (`Pid`, `Ref`, `Name`, `Tick`, `ExitReason`, `MsgPayload`, `Envelope`) | `antt/src/Types.antt` | **PROVED** | 16/16 decls admitted (`antt check --no-cache` + `antt-core`), 0 holes, 0 axioms |
| Mailbox & selective receive (`enqueue`, `selective_recv`, per-sender FIFO, soundness, exhaustiveness, length) | `antt/src/Mailbox.antt` | **PROVED** | 15/15 decls admitted (`antt check --no-cache` + `antt-core`), 6 theorems proved |
| Process runtime (`spawn`, `spawn_link`, `send`, `recv_selective`, `link`/`unlink`, `monitor`/`demonitor`, `exit_proc`, `send_exit_signal`, `register`/`whereis`, timers) | `antt/src/Runtime.antt` | **PROVED** | 63/63 decls admitted (`antt check --no-cache` + `antt-core`, 5,576 kernel items in 0.11s), 12 theorems proved including `fire_monitors-idempotent` (DOWN at most once) and `exit_kill-untrappable` |
| Rattle `.rt` runtime core (`otp_runtime`) | `crates/otp_runtime/` | In progress | — |

## Phase 3: OTP Behaviours

| Component | Status |
|---|---|
| `gen_server` (AnTT + Rattle) | Pending |
| `supervisor` (AnTT + Rattle) | Pending |
| `gen_statem` (AnTT + Rattle) | Pending |
| `gen_event` (AnTT + Rattle) | Pending |
| `application` + `application_controller` (AnTT + Rattle) | Pending |

## Phase 4: Conformance Tests & Differential Verification

| Component | Status |
|---|---|
| Formal AnTT conformance traces (`antt/src/Conformance.antt`) | Pending |
| Executable Rattle conformance test runner (`crates/otp_tests/`) | Pending |
| Real Erlang/OTP 29.2 differential test harness (`diff_tests/`) | Pending |

## Phase 5: Supervised Application Example

| Component | Status |
|---|---|
| Let-it-crash supervised counter/echo app (`crates/otp_example/`) | Pending |
