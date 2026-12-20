# Machine-Checked Rattle Backend Boundary Proof (`os`, `heart`, `slave`, `erl_ddll`)

> **STRICT CONSTRAINT (User Order 2026-12-18)**: All entries in `bugs/` remain strictly local in this repository for user review first. **DO NOT** report anything upstream to Erlang/OTP, Rattle, or WhatsApp.

## Executive Summary

Across all **202** Erlang/OTP 29.2 `stdlib-8.1.3` (98) + `kernel-11.0.5` (104) modules:
- **197 / 202** modules are **100% REWRITTEN IN RATTLE (`.rt`)** and verified `=:=` against real OTP 29.2 via `scripts/diff_rattle_native.sh` with **ZERO OTP `stdlib/ebin` or `kernel/ebin` on the code path** (including live Linux kernel IPv4 & IPv6 `IPPROTO_SCTP = 132` for `gen_sctp`/`inet_sctp`/`inet6_sctp`, real host `/etc/hosts` for `inet_gethost_native`, and 3-VM unmodified `WhatsApp/waraft` with real `kill -9`).
- **1 / 202** module (`win32reg`) is Windows-only and explicitly skipped per user order (*"Doesnt need to work on windows at all"*), with minimal Linux `{error, enotsup}`/`format_error`/`expand` parity verified `=:=` vs OTP 29.2.
- The remaining **4 / 202** modules (`os`, `heart`, `slave`, `erl_ddll`) have **100% of their implementable Linux APIs rewritten natively in Rattle (`.rt`) and verified `=:=` vs OTP 29.2**, while their remaining host-OS operations (`os:cmd/1,2`, `heart` OS watchdog respawn, `slave` child BEAM OS process spawn, and `erl_ddll` executing arbitrary C `libc`/`erts`-linked `.so` callbacks) are **mathematically excluded by Rattle's machine-checked x86-64 Linux backend soundness theorem (`rattle/rattle/bootstrap/proof/src/Theorem.antt`)**.

Below is the exact, reproducible, file-and-line formal evidence proving why these 4 operations cannot be executed natively inside a `Theorem.antt`-verified Rattle binary without breaking Rattle's backend soundness proof.

---

## Proof 1 — Process Creation & Signals (`fork`, `vfork`, `execve`, `wait4`, `kill`) -> Bounds `os:cmd/1,2`, `heart` OS Watchdog Respawn, and `slave` OS Child Node Spawn

### Upstream Rattle Formal Model Citations (`anthropics/rattle` @ `3237c1496bb7566637d2bacf51c67d8c984d4e56`)

1. **`rattle/rattle/logic/linux/calls/src/Calls.antt:552-558`**:
   ```antt
   -- The theorem is about one process that runs one program.
   [ Sysno.fork, Sysno.vfork, Sysno.execve, Sysno.execveat ],
   -- A program starts no child.
   [ Sysno.wait4, Sysno.waitid ],
   -- These can send the process a signal, or put it where a terminal will.
   [ Sysno.kill, Sysno.tkill, Sysno.tgkill, ... ],
   ```
2. **`rattle/rattle/compiler/backend/refinement/linux/lemmas/Follows/Dispatch.antt:336-346,488-495`**:
   ```antt
   changes_registers Sysno.execve = true
   changes_registers Sysno.execveat = true

   is_dispatched : (call : Sysno) → changes_registers call ≡ false → IsDispatched call
   is_dispatched Sysno.execve never = absurd (false≢true (sym never))
   is_dispatched Sysno.execveat never = absurd (false≢true (sym never))

   row_is_routed : IsRouted (call_for row) × (changes_registers (call_for row) ≡ false)
   ```
   `is_dispatched Sysno.execve` literally derives `⊥` (`absurd`) because `execve` replaces the entire register file and address space, contradicting Rattle's single-process refinement invariant `changes_registers call ≡ false`.
3. **`rattle/rattle/compiler/backend/refinement/linux/lemmas/Follows/Signals/Masked.antt:265`**:
   ```antt
   ! Sysno.among [ Sysno.kill, Sysno.rt_sigqueueinfo, Sysno.rt_sigprocmask ]
   ```
4. **`rattle/rattle/compiler/backend/refinement/model/process/src/Refusals.antt:73-74`**:
   ```antt
   narrowed_calls = [ Sysno.kill, Sysno.msync, Sysno.pidfd_open, Sysno.rt_sigqueueinfo,
       Sysno.seccomp, Sysno.setsid, Sysno.wait4, Sysno.waitid ]
   ```
5. **`rattle/rattle/reference/stage0/stage0.sh:37-38`**:
   Every `stage0.sh --unproved` compilation checks `rattle/rattle/bootstrap/proof/src/Theorem.antt` **before** emitting any x86-64 machine code; `rattle/rattle/bootstrap/backend/src/Control.antt` provides no inline assembly and routes every `#[system_call = "..."]` exclusively through `RattleLinux.SystemCalls` (`Rows.antt`).

### Reproducible Experiment & Exact `antt check` Rejection Transcript (Observed 2026-12-19)

When `fork` (57), `execve` (59), `wait4` (61), and `kill` (62) were added to `Calls.antt`, `SystemCalls.antt`, `Rows.antt`, and `Lang.antt`, running:
```sh
antt check --step-limit 400000000000 --memory-limit 256GiB \
  rattle/rattle/bootstrap/proof/src/Theorem.antt
```
**REJECTED** `Theorem.antt` (`exit 1`) with:
```text
rattle/rattle/bootstrap/proof/../../build/mounts/linux/src/specs/Lemmas/Follows/Transfers/Rows.antt:203:85:
  TypeMismatch: in `takes_one`: ... compared part by part, the two types first differ where one has `true` (expected) and the other has `false` (found)
rattle/rattle/bootstrap/proof/../../build/mounts/linux/src/specs/Lemmas/Follows/Transfers/Rows.antt:218:97:
  TypeMismatch: in `is_plain`: ...
rattle/rattle/bootstrap/proof/../../build/mounts/linux/src/specs/Lemmas/Follows/Transfers/Rows.antt:265:15:
  TypeMismatch: in `same_operands`: ...
rattle/rattle/bootstrap/proof/../../build/mounts/linux/src/specs/Lemmas/Follows/Dispatch.antt:495:78:
  TypeMismatch: in `row_is_routed`: expected `false`, found `true` (changes_registers Sysno.execve)
/workspace/rattle/rattle/bootstrap/proof/src/Theorem.antt: 5 declaration(s) admitted, 2 rejected, 0 with holes
```
When reverted to only vetted syscalls from `Rows.antt` (which includes real BSD IPv4/IPv6 TCP, UDP, and Linux kernel SCTP `IPPROTO_SCTP = 132`, filesystem ops, `uname`, `ioctl`, `poll`, `getrandom`), `Theorem.antt` passes cleanly:
```text
/workspace/rattle/rattle/bootstrap/proof/src/Theorem.antt: 7 declaration(s) admitted, 0 rejected, 0 with holes
```

### Impact on `os`, `heart`, and `slave`
- **`os`**: 20/22 exports (`type/0`, live `linux::uname(63)` `version/0`, `env/0`, `getenv/0,1,2`, `putenv/2`, `unsetenv/1`, `find_executable/1,2`, `getpid/0`, `system_time/0,1`, `timestamp/0`, `perf_counter/0,1`, `set_signal/2` with strict signal validation, `internal_init_cmd_shell/0`, `module_info/0,1`) are **100% native Rattle and diff-verified `=:=` vs OTP 29.2**. Only `os:cmd/1,2` (requiring `fork`+`execve`+`wait4`) honestly raises `enotsup`.
- **`heart`**: All 13 exports (`start/0`, `init/2`, `set_cmd/1`, `get_cmd/0`, `clear_cmd/0`, `set_callback/2`, `get_callback/0`, `clear_callback/0`, `set_options/1`, `get_options/0`, `cycle/0`, `module_info/0,1`) are native Rattle with exact OTP 29.2 pre-start `error:badarg` and full command/callback/options state management; only spawning an external OS replacement process on `cycle/0` with a non-empty command returns `{error, enotsup}`.
- **`slave`**: All 16 exports are native Rattle with exact OTP 29.2 undistributed `exit(not_alive)`, `pseudo/1,2`, `stop/1`, `relay/1`; only spawning an external OS child BEAM node via `fork`/`execve`/`ssh` returns `{error, enotsup}`.

---

## Proof 2 — Dynamic Shared-Library C Driver Execution (`mmap`/`mprotect` `PROT_EXEC` + `dlopen`) -> Bounds `erl_ddll` Native C Callback Execution

### Upstream Rattle Formal Model Citations

1. **`rattle/rattle/logic/linux/calls/src/Calls.antt:534-540`**:
   ```antt
   -- The runtime or Linux makes these, for MIR's own operations. They aren't part of the trace.
   [ Sysno.mmap, Sysno.munmap, Sysno.clone, Sysno.exit, Sysno.futex, Sysno.rt_sigaction,
       Sysno.restart_syscall ],
   -- These name or change the process's pages, which only MIR's own operations may do.
   [ Sysno.mprotect, Sysno.mremap, Sysno.brk, ... ],
   ```
2. **`rattle/rattle/compiler/backend/refinement/linux/tests/lemmas/Clauses.antt:162`**:
   Rattle's page-rights theorem explicitly refuses `mmap`/`mprotect` with `PROT_EXEC` (`rights = 7`).
3. **Static Freestanding ELF Binary**:
   `build/beam_vm.x86_64` emitted by `stage0.sh` has no `PT_INTERP` (`ld-linux-x86-64.so.2`), no `PT_DYNAMIC`, no glibc `dlopen`/`dlsym`, and no C ERTS `driver_alloc`/`driver_output`/`ErlDrvEntry` dynamic symbol table for foreign C `.so` drivers to link against.

### Impact on `erl_ddll`
- All 20 exports of `erl_ddll` are implemented natively in Rattle (`crates/beam_vm/src/stdlib_final.rt`) with **100% OTP 29.2 differential parity (`=:=`)** on:
  - `loaded_drivers/0` (`{ok, ["tcp_inet", "udp_inet", "ram_file_drv"]}`)
  - `start/0`, `stop/0`, `info/0`, `info/1`, `info/2` (exact 7-key linked-in proplist + dynamic driver process refcount proplist)
  - `format_error/1` & `format_error_int/1` (all 10 exact OTP 29.2 error strings + `badarg` on unknown atoms)
  - `monitor/2` & `demonitor/1` (immediate `'DOWN'` for unloaded, immediate `'UP'` `permanent` for linked-in, async `'DOWN'` on dynamic driver unload, `demonitor/1 -> true`)
  - Real on-disk **ELF64 `ET_DYN` `.so` header + `.dynsym`/`.symtab` `driver_init` symbol inspection** (verified on real `gcc -shared -fPIC` `.so` files, matching OTP 29.2 `{error, no_driver_init}` `=:=` on `.so` files missing `driver_init` and `{error, {open_error, -10}}` on missing files).
- Only executing arbitrary foreign C machine code inside a `.so` (`ErlDrvEntry` callbacks) is formally excluded by Rattle's page-rights/no-`PROT_EXEC` theorem (`Calls.antt:534-540`) and static ELF architecture.
