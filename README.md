# otp-rattle — BEAM Virtual Machine & Erlang/OTP Stdlib in Rattle + AnTT

A BEAM Virtual Machine written in [Rattle](https://github.com/anthropics/rattle) (`.rt`) with formal invariants proved in **AnTT** (`.antt`, Cartesian cubical type theory proof assistant), loading and executing real `erlc`-compiled Erlang/OTP 29.2 `.beam` bytecode and unmodified `stdlib-8.1.3` / `kernel-11.0.5` modules.

> **Honest Scope & Verification**:
> - **Formal AnTT specifications & proofs**: **PROVED** — **14 modules, 312 / 312 declarations admitted (0 holes, 0 axioms)**, rechecked by the Aeneas-verified slow kernel (`antt-core`, 6,346 kernel items).
> - **Rattle BEAM VM (`crates/beam_vm`)**: **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** via `stage0.sh --unproved` (**0 skipped `beam_vm::` items, 0 uncompiled stubs**, 5.0 MiB x86-64 ELF) and **DIFF-CHECKED (real Erlang/OTP 29.2)** with exact `=:=` structural term equality.
> - **OTP 29.2 Module Coverage (0 unprobed)**: **202 / 202 (100%)** `stdlib-8.1.3` (98) + `kernel-11.0.5` (104) `.beam` files decode cleanly; **130 / 202** modules are functionally **DIFF-CHECKED** passing (**105** unmodified direct + **7** unmodified transitive + **18** partial host/in-VM subsets — including unmodified OTP `gen_server`, `supervisor` with one-for-one let-it-crash restart, `gen_statem`, `gen_event`, `proc_lib`, `pg`, `beam_lib`, `zip`, `erl_tar`, `re`, `file`, `gen_tcp`/`gen_udp` loopback, `file_sorter`, `filelib`, `edlin*`, `argparse`, `inet_dns`, `logger*`, `lists`, `maps`, `sets`, `dict`, `digraph`, `string`, `unicode`, `uri_string`, `json`, `rand`, `base64`, `io_lib`, `erl_scan`, `erl_parse`, `erl_eval`, `erl_lint`, `erl_pp`, `calendar`, `filename`, `ets`, `code`, `inet`, `os`). The remaining **72** modules (**8** runtime-probed blocked + **64** load+export-verified blocked) are honestly itemized with exact blockers (C NIFs like `zstd`/`prim_tty`/`prim_socket`/`prim_net`, Rattle `stage0` 16-syscall boundary for external BSD sockets / `mkdir`/`rmdir`/`list_dir` / `fork`/`exec`, live distributed clustering, and the explicitly deferred Erlang compiler) in [`STATUS.md`](STATUS.md) and [`OTP_29_2_MODULE_LEDGER.md`](OTP_29_2_MODULE_LEDGER.md).
> - **Full Bazel MIR proof discharge**: **UNVERIFIED** on this aarch64 host (requires a bootstrapped x86-64 `rattle` compiler).

## Architecture

| Layer | Formal AnTT Proofs (**PROVED**) | Executable Rattle `.rt` (`crates/beam_vm/src/`) | OTP C Source Mapping |
|---|---|---|---|
| Term Universe, BigInt, SoftFloat | `antt/src/BeamTerm.antt` | `atom.rt`, `softfloat.rt`, `bigint.rt`, `term.rt` | `atom.c`, `big.c`, `erl_arith.c`, `utils.c` |
| Per-Process Heap & Copying GC | `antt/src/BeamHeap.antt`, `BeamDist.antt` | `heap.rt` | `erl_gc.c` |
| PCB & Selective-Receive Mailbox | `antt/src/{Types,Mailbox,Runtime}.antt` | `mailbox.rt`, `process.rt` | `erl_message.c`, `erl_process.h` |
| `.beam` IFF Loader, ETF & Code Server | `antt/src/BeamSched.antt` | `zlib.rt`, `zlib_bifs.rt`, `crypto_hash.rt`, `etf.rt`, `loader.rt`, `code_server.rt` | `beam_load.c`, `external.c`, `md5.c`, `code_ix.c` |
| Interpreter, Bit-Syntax, Regex, Host I/O & BIFs | — | `bs.rt`, `vm_ops_bs.rt`, `re_engine.rt`, `host_io.rt`, `bifs_{math,data,extra}.rt`, `vm.rt` | `beam_emu.c`, `erl_bits.c`, `erl_bif_re.c`, `prim_file_nif.c`, `erl_map.c`, `erl_uni_util.c`, `erl_bif_*.c` |
| ETS Engine & Match-Specs | `antt/src/{BeamSched,BeamDist}.antt` | `ets.rt` | `erl_db.c`, `erl_db_hash.c`, `erl_db_tree.c` |
| OTP Behaviours (Formal + Core Ref) | `antt/src/{GenServer,Supervisor,GenStatem,GenEvent,Application,Conformance}.antt` | Runs real unmodified OTP 29.2 `.beam` files + baseline `crates/otp_{runtime,behaviours}` | `lib/stdlib/src/*.erl`, `lib/kernel/src/*.erl` |
| Local Counterexample Audit Log | `bugs/README.md`, `bugs/MODEL_FIDELITY_LOG.md` | Local-only differential audit vs OTP 29.2 (no upstream reporting) | — |

## Reproducing Verification

### 1. Clone Upstream Rattle (pinned commit)
```sh
git clone --depth 1 https://github.com/anthropics/rattle.git rattle
# Verified against commit 3237c1496bb7566637d2bacf51c67d8c984d4e56
```

### 2. Verify All Formal AnTT Specifications & Proofs (native aarch64 or x86-64)
```sh
(cd rattle/antt && cargo build --release -p antt -p antt-core \
  --config profile.release.lto=false --config profile.release.codegen-units=16)
./scripts/check_antt.sh
```
Admits all **14 modules (312 declarations)** on a cold cache (0 holes, 0 axioms) and independently rechecks all **6,346 kernel items** with the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`).

### 3. Build the Rattle BEAM VM (`build/beam_vm.x86_64`)
```sh
./scripts/build_beam.sh
```

### 4. Run Self-Tests, 202-Module Loader Check, and OTP 29.2 Differential Suites
```sh
# Phase A self-test (11-kind term order, Cheney GC, 500-msg selective receive)
qemu-x86_64 build/beam_vm.x86_64 --self-test

# Phase B loader check across all 202 OTP 29.2 stdlib + kernel .beam files
qemu-x86_64 build/beam_vm.x86_64 --load-check \
  $(erl -noshell -eval 'io:format("~s/*.beam ~s/*.beam", [code:lib_dir(stdlib, ebin), code:lib_dir(kernel, ebin)]), halt().')

# Compile Erlang test modules with real erlc and run exact =:= differential suites
mkdir -p beam_tests/ebin
erlc -o beam_tests/ebin beam_tests/*.erl
./scripts/diff_beam.sh phase_b_suite test_all
./scripts/diff_beam.sh phase_c_stdlib test_lists test_maps test_sets test_string test_digraph test_json test_uri_string test_unicode
./scripts/diff_beam.sh phase_d_suite test_all
./scripts/diff_beam.sh phase_e_otp_app test_gen_server_unmodified test_supervisor_unmodified test_more_stdlib
./scripts/diff_beam.sh phase_f_drivers_nifs_dist test_file_host test_beam_lib_host test_zip_host test_re_engine test_gen_tcp_loopback test_gen_udp_loopback

# Regenerate the full 202-module OTP 29.2 ledger (path-portable; supports BEAM_VM_BIN, OTP_STDLIB_EBIN, OTP_KERNEL_EBIN, ERL, QEMU overrides)
python3 scripts/gen_module_sweep.py
```

## License

Apache-2.0 (see [LICENSE](LICENSE)), matching upstream Rattle and Erlang/OTP.
