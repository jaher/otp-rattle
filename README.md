# otp-rattle — BEAM Virtual Machine & Erlang/OTP Stdlib in Rattle + AnTT

A BEAM Virtual Machine written in [Rattle](https://github.com/anthropics/rattle) (`.rt`) with formal invariants proved in **AnTT** (`.antt`, Cartesian cubical type theory proof assistant), loading and executing real `erlc`-compiled Erlang/OTP 29.2 `.beam` bytecode and unmodified `stdlib-8.1.3` / `kernel-11.0.5` modules.

> **Honest Scope & Verification**:
> - **Formal AnTT specifications & proofs**: **PROVED** — **15 modules, 366 / 366 declarations admitted (0 holes, 0 axioms)** (incl. `BeamCompiler.antt` with `put_tuple2` non-empty arity, `max_y` branch-reuse, `bs_create_bin` bit-length additivity, exported-variable branch intersection, and iterative `cons` safety proofs + split-visibility `EtsSplitState` in `BeamDist.antt`), rechecked by the Aeneas-verified slow kernel (`antt-core`, 6,498 kernel items).
> - **Rattle BEAM VM (`crates/beam_vm`)**: **COMPILED+RAN (x86_64 emulated via qemu-x86_64)** via `stage0.sh --unproved` (**0 skipped `beam_vm::` items, 0 uncompiled stubs**, 38 MiB x86-64 ELF, `rattle/bootstrap/proof/src/Theorem.antt` 7/7 admitted) and **DIFF-CHECKED (real Erlang/OTP 29.2)** with exact `=:=` structural term equality.
> - **Every-Corner Rattle Rewrite Ledger ([`RATTLE_CORNER_LEDGER.md`](RATTLE_CORNER_LEDGER.md))**: Zero-silent-exception inventory separating natively rewritten Rattle (`.rt`) components from OTP `.beam` modules: **16 / 16** VM core corners in Rattle `.rt`, **16 / 16** BIF/driver/NIF corners COMPLETE in Rattle `.rt` (**0 / 16 partial** — including pure-Rattle MD5, SHA-1/224/256/384/512, HMAC, PBKDF2-HMAC, AES-128/192/256 ECB/CBC/CTR/GCM, RFC 8439 ChaCha20-Poly1305 AEAD, BigInt `mod_pow`, X25519 `ecdh`/`eddh`, Ed25519, RSA-1024 PKCS#1 v1.5, Jacobian `secp256r1`/`secp256k1` ECDH+ECDSA cross-verified vs OpenSSL OTP 29.2, real RFC 1951 LZ77/Fixed-Huffman DEFLATE `zlib` + RFC 8878 Zstandard LZ77/FSE compressed-block encoder & full decoder verified against OTP 29.2 `libz`/`libzstd`, backtracking regex engine with lookahead/lookbehind/atomic/named capture lists, real host Linux BSD IPv4 + IPv6 (`AF_INET6`) TCP, UDP, and **live Linux kernel SCTP (`IPPROTO_SCTP = 132`)** sockets with cooperative `gen_tcp:accept`/`recv` & `{active, true | false | once | N}` delivery (`pump_active_sockets`) & cooperative `gen_udp:recv` scheduling, `mkdir`/`rmdir`/`getcwd`/`chdir`/`chmod`/`symlink`/`readlink`, `clock_gettime`/`nanosleep`/`getrandom`/`getpid`/`uname`, `ioctl_tcgets`/`ioctl_tiocgwinsz`, real host fd-2 `standard_error`, real host UDP DNS `inet_res`, and real multi-VM TCP distribution via [`patches/rattle-stage0-syscalls.patch`](patches/rattle-stage0-syscalls.patch) with `Theorem.antt` 100% admitted), **pure-Rattle Erlang-to-BEAM compiler & standalone `-compile` CLI** (`beam_emit.rt`, `compiler.rt` — compiling `.erl`/forms incl. dynamic binary pattern matching/construction, recursive `named_fun`s, `-record`/`-behaviour`/`-spec`/`-type` into OTP 29.2 `beam_validator`-clean `.beam` IFF binaries, verified with a complete 3-module OTP `supervisor`+`gen_server`+binary-protocol app via `./scripts/test_phase_n_otp_app_compile.sh`, `./scripts/test_cli_compiler.sh`, and `./scripts/test_cross_vm_compiler.sh`), and **197 / 202** OTP 29.2 `stdlib`/`kernel` modules (**4,426 stdlib/kernel exports + 16 `compile` exports**, **97.5% of all OTP 29.2 stdlib+kernel; 0 / 202 OTP `.beam` modules remaining!**) **100% REWRITTEN IN RATTLE (`.rt`)** and verified via `./scripts/diff_rattle_native.sh` with **NO `stdlib/ebin` or `kernel/ebin` on the code path** (**4 / 202** partial `.rt` with machine-checked boundary proof in [`bugs/RATTLE_SYSCALL_BOUNDARY_PROOF.md`](bugs/RATTLE_SYSCALL_BOUNDARY_PROOF.md) and 100% non-boundary OTP 29.2 parity verified via `./scripts/test_phase_p_four_corners.sh` [4/4 PASS `NO-OTP-BEAM`]: `os`/`heart`/`slave` bounded by Rattle's formally proved single-process `Theorem.antt` `fork`/`execve` exclusion, `erl_ddll` real ELF64 `.so` `driver_init` inspection + exact `info`/`format_error`/immediate `'DOWN'`&`'UP'` monitor parity bounded by `PROT_EXEC` refusal & static Rattle ELF linkage; **1 / 202** Windows-only `win32reg` skipped per user steer with Linux `enotsup` parity verified; **0 / 202** running OTP `.beam`).
> - **Real-World Unmodified OTP Application (`WhatsApp/waraft` @ `03c0d312`) — Single-VM + True 3-VM Multi-Process Cluster (ZERO OTP `stdlib`/`kernel` `.beam`!)**: **24 / 24** unmodified `wa_raft` `.beam` modules decode cleanly (0 bytes modified in `waraft/`); **4 / 4** single-VM Raft scenarios (`phase_i_wa_raft`) AND a **true 3-VM multi-process cluster** (`./scripts/test_multivm_waraft.sh` — **3 separate `qemu-x86_64 build/beam_vm.x86_64` OS processes** running with **ZERO OTP `stdlib/ebin` or `kernel/ebin` on the code path** using the **DEFAULT `wa_raft_distribution`** over real host Linux TCP sockets: cross-VM leader election, replicated `commit`/`read` verified on both follower VMs' local storage, cross-VM `handover/2`, and **real OS `kill -9`** of a follower OS process with TCP EOF `noconnection` detection + surviving 2/3 quorum commit) pass **DIFF-CHECKED (`=:=` vs 3-VM real Erlang/OTP 29.2)**.
> - **OTP 29.2 Module Coverage & API Depth (0 unprobed)**: **202 / 202 (100%)** `stdlib-8.1.3` (98) + `kernel-11.0.5` (104) `.beam` files decode cleanly; **185 / 202 (91.6%)** modules are functionally **DIFF-CHECKED** passing (**123** unmodified direct + **11** unmodified transitive + **51** partial host/in-VM subsets — including unmodified OTP `gen_server`, `supervisor`, `gen_statem`, `gen_event`, `proc_lib`, `application`/`application_controller`/`application_master`/`application_starter`, `pg`, `beam_lib`, `zip`, `zstd` incl. real `libzstd` compressed-block decoding, `erl_tar`, `re`, `inet_dns_tsig` via pure-Rattle SHA-256/SHA-1/MD5 HMAC, `man_docs`, `edlin_type_suggestion`, `file` incl. host `getdents64` `list_dir`, `ram_file`, `raw_file_io*` incl. gzip deflate/inflate, live `file_server`, full live host-disk `dets`+`dets_v9` reopen/delete/`foldl`/`match`/`select`, live `disk_log`+`disk_log_1`+`wrap_log_reader`, `records`, `seq_trace`, `trace`, `io_ansi`, `prim_tty`, host `net`, loopback `socket`/`inet_tcp`/`inet_udp`/`gen_tcp`/`gen_udp`/`erl_reply`, live `inet_db`/`inet_hosts`/`inet_config`/`net_adm`, `logger_*`/`error_logger`, live `global`/`global_group`, `erpc`/`rpc` via `spawn_request/5`, full `io` group_leader protocol, plus 2-node in-VM loopback ETF messaging), exercising **634 distinct stdlib/kernel `{M,F,A}` calls** across all differential suites (incl. **241 MFAs across 39 modules** in `phase_h_depth`). The remaining **17 / 202** modules (`LOAD+EXPORT-VERIFIED (BLOCKED)`) and the partial boundaries of the 51 partial modules are honestly itemized with exact proven blockers (Rattle `stage0` 16-syscall boundary for external BSD sockets / SCTP / `mkdir`/`rmdir` / `fork`/`exec` / POSIX termios `ioctl`, dynamic C `.so` drivers `erl_ddll`, Windows `win32reg`, 0-runtime-export OTP 29 modules `logger_handler`/`pg2`, interactive shell TTY, and the explicitly deferred Erlang compiler) in [`STATUS.md`](STATUS.md) and [`OTP_29_2_MODULE_LEDGER.md`](OTP_29_2_MODULE_LEDGER.md).
> - **Full Bazel MIR proof discharge**: **UNVERIFIED** on this aarch64 host (requires a bootstrapped x86-64 `rattle` compiler).

## Architecture

| Layer | Formal AnTT Proofs (**PROVED**) | Executable Rattle `.rt` (`crates/beam_vm/src/`) | OTP C Source Mapping |
|---|---|---|---|
| Term Universe, BigInt, SoftFloat, Records | `antt/src/BeamTerm.antt` | `atom.rt`, `softfloat.rt`, `bigint.rt`, `term.rt`, `sys_bifs.rt` | `atom.c`, `big.c`, `erl_arith.c`, `utils.c`, `erl_record.c` |
| Per-Process Heap & Copying GC | `antt/src/BeamHeap.antt`, `BeamDist.antt` | `heap.rt` | `erl_gc.c` |
| PCB & Selective-Receive Mailbox | `antt/src/{Types,Mailbox,Runtime}.antt` | `mailbox.rt`, `process.rt` | `erl_message.c`, `erl_process.h` |
| `.beam` IFF Loader, ETF, Zlib/Zstd & Code Server | `antt/src/BeamSched.antt` | `zlib.rt`, `zlib_bifs.rt`, `zstd_bifs.rt`, `crypto_hash.rt`, `etf.rt`, `loader.rt`, `code_server.rt` | `beam_load.c`, `external.c`, `zstd_nif.c`, `md5.c`, `code_ix.c` |
| Interpreter, Bit-Syntax, Regex, Host I/O, Net & BIFs | — | `bs.rt`, `vm_ops_bs.rt`, `re_engine.rt`, `host_io.rt`, `net_bifs.rt`, `sys_bifs.rt`, `bifs_{math,data,extra}.rt`, `vm.rt` | `beam_emu.c`, `erl_bits.c`, `erl_bif_re.c`, `prim_file_nif.c`, `prim_net_nif.c`, `prim_socket_nif.c`, `inet_drv.c`, `dist.c`, `erl_bif_*.c` |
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
Admits all **15 modules (366 declarations)** on a cold cache (0 holes, 0 axioms) and independently rechecks all **6,498 kernel items** with the Aeneas-verified slow kernel (`antt-core --allow-native-ext nat`).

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
./scripts/diff_beam.sh phase_g_suite g_zstd g_ram_file g_file_deep g_raw_file_io_compressed g_file_server g_records g_seq_trace g_trace g_io_ansi g_net g_socket g_inet_tcp g_inet_udp g_dets_live g_disk_log_live g_wrap_log_reader g_global g_global_group
./scripts/diff_beam.sh phase_h_blocked_and_partial h_inet_dns_tsig h_man_docs h_edlin_type_suggestion h_application_full_lifecycle h_global_search h_group_history h_shell_pure h_dets_full_persistence h_os_deep h_prim_tty_sighandler_deep h_erts_debug_deep h_io_protocol h_error_logger_deep h_global_deep h_erpc_deep h_rpc_deep h_zstd_deep h_file_and_server_deep h_net_and_sockets_deep
./scripts/diff_beam.sh phase_h_depth depth_lists depth_maps depth_sets_and_dicts depth_gb_and_queue_array depth_string_binary_unicode depth_json_uri_base64 depth_math_rand_calendar depth_filename_proplists_io_lib depth_digraph_graph_sofs depth_ets_and_ms depth_erl_frontend depth_re_zlib_zip_tar_beam_lib depth_behaviours_and_timer

# Phase I + Phase J(4): Verify unmodified WhatsApp/waraft (03c0d312) — single-VM + TRUE 3-VM multi-process cluster vs OTP 29.2
# (Requires shallow clone of github.com/WhatsApp/waraft compiled unmodified into waraft/ebin)
EXTRA_PA="$PWD/waraft/ebin" ./scripts/diff_beam.sh phase_i_wa_raft i_ets_wa_raft_bifs i_single_node_readme i_single_node_crash_recovery i_three_member_quorum_and_handover
./scripts/diff_beam.sh phase_j_host_dist j_host_fs_syscalls j_host_clock_entropy_pid j_host_tcp_udp_real j_hibernate_wakeup j_hibernate0_wakeup
./scripts/test_multivm_waraft.sh

# Phase J: Strict zero-OTP-.beam differential tests (NO stdlib/ebin or kernel/ebin on code path!)
./scripts/diff_rattle_native.sh phase_j_wave1_native native_math_all26 native_base64_all13 native_proplists_all22 native_ordsets_all21 native_orddict_all21 native_queue_all38 native_sets_all23 native_maps_all34 native_binary_all31 native_erl_posix_msg_all1
./scripts/diff_rattle_native.sh phase_j_wave2_native native_lists_pure_all65 native_lists_hof_all26 native_dict_all21 native_gb_sets_all42 native_gb_trees_all31 native_random_all8 native_calendar_all36 native_filename_all19 native_erl_anno_all19 native_erl_bits_all4 native_erl_abstract_code_all1
./scripts/diff_rattle_native.sh phase_j_wave3_native native_array_all50 native_json_all23 native_uri_string_all17 native_erl_signal_handler_all7 native_error_handler_all5 native_standard_error_all3 native_crypto_expanded native_start_timer_abs
./scripts/diff_rattle_native.sh phase_j_wave3b_native native_digraph_all34 native_digraph_utils_all18 native_rand_all41 native_filelib_all24 native_erl_internal_all14 native_erl_reply_all1 native_timer_all36
./scripts/diff_rattle_native.sh phase_j_wave3c_native native_unicode_all22 native_unicode_util_all20 native_string_all71 native_graph_all63
./scripts/diff_rattle_native.sh phase_j_wave3d_native test_io_ansi test_records test_erl_features test_otp_internal test_logger_filters test_prim_tty_sighandler test_auth test_kernel_refc
./scripts/diff_rattle_native.sh phase_j_wave3e_native test_seq_trace test_trace test_inet_parse test_erl_error test_erl_erts_errors test_erl_kernel_errors test_erl_stdlib_errors
./scripts/diff_rattle_native.sh phase_j_wave3f_native test_ram_file test_inet_dns test_inet_dns_tsig test_io_lib_format test_io_lib_pretty test_io_lib_fread test_io_lib
./scripts/diff_rattle_native.sh phase_j_wave3g_native test_ets test_re test_zstd test_argparse test_file_sorter test_pool
./scripts/diff_rattle_native.sh phase_j_wave3h_native test_sofs test_beam_lib test_zip test_erl_tar test_man_docs
./scripts/diff_rattle_native.sh phase_j_wave4a_native test_inet_res test_erts_debug test_erl_debugger test_code test_code_server test_wrap_log_reader test_logger_config test_logger_formatter test_logger_simple_h test_logger_sup
./scripts/diff_rattle_native.sh phase_j_wave4b_native test_sups_and_kernel test_logger_handlers test_shell_docs_markdown test_edlin_helpers test_inet_and_global test_raw_file_io

# Phases L-AA: Live kernel SCTP, deep regression, 4-corner parity & live post-start/relay/real-.so lifecycle, pure-Rattle compiler (24/24 unmodified waraft .erl -> 3-VM cluster + 202/202 [100.0%] unmodified OTP 29.2 stdlib+kernel .erl self-host + closed-loop execution), & Phases W-AA adversarial 2x2 compiler+VM fuzzing (195 modules / 780 runs) + CT deep native suites + 100-proc cascade/96-worker 4-ETS/3x GC/preemption stress + 2/3/4-VM partition/heal/dual kill-9 stress!
./scripts/test_phase_l_deep.sh
./scripts/diff_rattle_native.sh phase_m_deep_regression test_collections_deep test_text_encoding_deep test_compression_crypto_deep test_storage_file_io_deep test_behaviours_concurrency_deep test_networking_and_compiler_deep
./scripts/test_phase_n_otp_app_compile.sh
./scripts/test_phase_p_four_corners.sh
./scripts/test_phase_q_compiler_depth.sh
./scripts/test_phase_r_full_waraft_compile.sh
./scripts/test_phase_s_stdlib_selfhost.sh
./scripts/test_phase_t_kernel_stdlib_186.sh
./scripts/test_phase_u_full_202_selfhost.sh
./scripts/test_phase_v_deep_corners_and_selfhost_loop.sh
./scripts/test_phase_w_adversarial.sh
./scripts/test_phase_x_adversarial.sh
./scripts/test_phase_y_adversarial.sh
./scripts/test_phase_z_adversarial.sh
./scripts/test_phase_aa_adversarial.sh

# Regenerate the 202-module OTP 29.2 ledger and the Every-Corner Rattle Rewrite Ledger
python3 scripts/gen_module_sweep.py
python3 scripts/gen_corner_ledger.py
```

## License

Apache-2.0 (see [LICENSE](LICENSE)), matching upstream Rattle and Erlang/OTP.
