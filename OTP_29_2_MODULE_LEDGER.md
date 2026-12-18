# Erlang/OTP 29.2 `stdlib-8.1.3` & `kernel-11.0.5` Complete Module Ledger

Generated automatically by `scripts/gen_module_sweep.py` against real Erlang/OTP 29.2
(`stdlib-8.1.3`: **98 modules**, `kernel-11.0.5`: **104 modules**, total **202 modules**).

Every single `.beam` file (**202 / 202 = 100%**) decodes cleanly via `beam_vm --load-check` under `qemu-x86_64`.

## Summary Counts (202 Total Modules)

- **`.beam` Loader Verified (`--load-check`)**: **202 / 202 (100%)**
- **RUNS UNMODIFIED (DIFF-CHECKED vs OTP 29.2, direct probe)**: **43**
- **RUNS UNMODIFIED (DIFF-CHECKED vs OTP 29.2, transitive dependency)**: **7**
- **Total Runtime-Verified Unmodified OTP 29.2 Modules**: **50**
- **Probed & Partial/Blocked (exact reason logged)**: **6**
- **Load-Verified, Blocked by C NIF (out of scope)**: **9**
- **Load-Verified, Blocked by OS/File/Socket/TTY/Zlib Port Driver**: **32**
- **Load-Verified, Blocked by Live Distribution / `net_kernel`**: **11**
- **Load-Verified, Unprobed Pure Erlang**: **94**

## `stdlib-8.1.3` (98 modules)

| Module | Exports | Status | Notes |
|---|---:|---|---|
| `argparse` | 11 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `array` | 52 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_array/0` => `99` |
| `base64` | 15 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_base64/0` => `<<111,116,112,50,57>>` |
| `beam_lib` | 30 | **BLOCKED (OS/port/driver)** | `phase_e_sweep:probe_beam_lib/0`: `[EXCEPTION] badarg` |
| `binary` | 33 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_binary/0` => `{<<98,99,100>>,[<<97>>,<<98>>,<<99>>]}` |
| `c` | 56 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `calendar` | 38 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_calendar/0` => `{5,true}` |
| `dets` | 66 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `dets_server` | 19 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `dets_sup` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `dets_utils` | 60 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `dets_v9` | 27 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `dict` | 23 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_dict/0` => `5` |
| `digraph` | 36 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_digraph/0` => `[a,b]` |
| `digraph_utils` | 20 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_digraph_utils/0` => `[a,b]` |
| `edlin` | 18 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `edlin_context` | 5 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `edlin_expand` | 13 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `edlin_key` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `edlin_type_suggestion` | 9 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `epp` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_epp/0` => `utf8` |
| `erl_abstract_code` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_anno` | 21 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by erl_scan, erl_parse, erl_eval, erl_pp |
| `erl_bits` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_bits/0` => `no_system_bitdefault` |
| `erl_compile` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_error` | 14 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_eval` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_eval/0` => `42` |
| `erl_expand_records` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_features` | 17 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by erl_scan, erl_parse |
| `erl_internal` | 16 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by erl_lint, erl_eval |
| `erl_lint` | 19 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_lint/0` => `true` |
| `erl_parse` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_parse/0` => `1` |
| `erl_posix_msg` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_pp` | 18 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_pp/0` => `[49,32,43,32,50]` |
| `erl_scan` | 18 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_scan/0` => `4` |
| `erl_stdlib_errors` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_tar` | 16 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `error_logger_file_h` | 8 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `error_logger_tty_h` | 10 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `escript` | 8 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `ets` | 78 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_ets/0` => `[{a,1}]` |
| `eval_bits` | 8 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `file_sorter` | 16 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `filelib` | 26 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `filename` | 21 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_filename/0` => `{[47,97,47,98,46,101,114,108],[46,101,114,108]}` |
| `gb_sets` | 44 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gb_sets/0` => `[1,2,3]` |
| `gb_trees` | 33 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gb_trees/0` => `7` |
| `gen` | 32 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by gen_server, gen_statem, supervisor |
| `gen_event` | 46 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gen_event/0` => `7` |
| `gen_fsm` | 32 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `gen_server` | 44 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gen_server/0` => `9` |
| `gen_statem` | 42 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gen_statem/0` => `{1,2}` |
| `graph` | 65 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `io` | 55 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `io_ansi` | 155 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `io_lib` | 70 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_io_lib/0` => `[120,58,55]` |
| `io_lib_format` | 14 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by io_lib:format/2 |
| `io_lib_fread` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `io_lib_pretty` | 12 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by io_lib |
| `json` | 25 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_json/0` => `123` |
| `lists` | 93 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_lists/0` => `{[1,2,3],10}` |
| `log_mf_h` | 10 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `man_docs` | 5 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `maps` | 36 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_maps/0` => `6` |
| `math` | 28 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_math/0` => `true` |
| `ms_transform` | 6 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `orddict` | 23 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_orddict/0` => `9` |
| `ordsets` | 23 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_ordsets/0` => `[1,2,3]` |
| `otp_internal` | 5 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `peer` | 27 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `pool` | 18 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `proc_lib` | 41 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_proc_lib/0` => `ok` |
| `proplists` | 24 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_proplists/0` => `{42,true}` |
| `qlc` | 38 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `qlc_pt` | 5 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `queue` | 40 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_queue/0` => `{value,x}` |
| `rand` | 43 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_rand/0` => `27` |
| `random` | 10 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `re` | 17 | **BLOCKED (NIF)** | `phase_e_sweep:probe_re/0`: `[EXCEPTION] undef` |
| `records` | 10 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `sets` | 25 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_sets/0` => `[1,2,3]` |
| `shell` | 33 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `shell_default` | 78 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `shell_docs` | 22 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `shell_docs_markdown` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `slave` | 16 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `sofs` | 85 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_sofs/0` => `[1,2,3]` |
| `string` | 73 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_string/0` => `{5,[72,73],[111,107]}` |
| `supervisor` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_supervisor/0` => `12` |
| `supervisor_bridge` | 13 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `sys` | 39 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by gen_server, gen_statem, supervisor |
| `timer` | 38 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_timer/0` => `3000` |
| `unicode` | 24 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_unicode/0` => `<<111,107,45,206,187>>` |
| `unicode_util` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_unicode_util/0` => `[97|<<98>>]` |
| `uri_string` | 19 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_uri_string/0` => `<<101,114,108,97,110,103,46,111,114,103>>` |
| `win32reg` | 15 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `zip` | 24 | **BLOCKED (OS/port/driver)** | `phase_e_sweep:probe_zip/0`: `{error,{'EXIT',undef}}` |
| `zstd` | 19 | **BLOCKED (NIF)** | `phase_e_sweep:probe_zstd/0`: `[EXCEPTION] undef` |

## `kernel-11.0.5` (104 modules)

| Module | Exports | Status | Notes |
|---|---:|---|---|
| `application` | 41 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `application_controller` | 48 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `application_master` | 8 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `application_starter` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `auth` | 20 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `code` | 71 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `code_server` | 11 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `data_publisher` | 15 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `disk_log` | 50 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `disk_log_1` | 46 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `disk_log_server` | 14 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `disk_log_sup` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `dist_ac` | 16 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `dist_util` | 16 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `erl_boot_server` | 20 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_compile_server` | 8 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_ddll` | 20 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `erl_debugger` | 15 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `erl_distribution` | 7 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `erl_epmd` | 22 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_erts_errors` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_kernel_errors` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_reply` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erl_signal_handler` | 9 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `erpc` | 35 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `error_handler` | 7 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_error_handler/0` => `[2,1]` |
| `error_logger` | 31 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `erts_debug` | 35 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `file` | 71 | **BLOCKED (NIF)** | `phase_e_sweep:probe_file/0`: `[EXCEPTION] undef (missing=erlang:dt_spread_tag/1)` |
| `file_io_server` | 6 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `file_server` | 12 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `gen_sctp` | 25 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `gen_tcp` | 16 | **PARTIAL / BLOCKED** | `phase_e_sweep:probe_gen_tcp/0`: `[EXCEPTION] undef (missing=undefined:getserv/1)` |
| `gen_tcp_socket` | 31 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `gen_udp` | 15 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `gen_udp_socket` | 27 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `global` | 39 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `global_group` | 35 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `global_search` | 9 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `group` | 16 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `group_history` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `heart` | 13 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet` | 101 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_inet/0` => `{ok,{127,0,0,1}}` |
| `inet6_sctp` | 17 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet6_tcp` | 25 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet6_tcp_dist` | 12 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet6_udp` | 17 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet_config` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet_db` | 88 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet_dns` | 35 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet_dns_tsig` | 6 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet_epmd_dist` | 27 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `inet_epmd_socket` | 13 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet_gethost_native` | 14 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet_hosts` | 5 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet_parse` | 35 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet_res` | 29 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `inet_sctp` | 17 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet_tcp` | 25 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `inet_tcp_dist` | 32 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `inet_udp` | 17 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `kernel` | 6 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `kernel_config` | 10 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `kernel_refc` | 10 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `local_tcp` | 22 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `local_udp` | 16 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `logger` | 79 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_backend` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_config` | 16 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_disk_log_h` | 15 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_filters` | 6 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_formatter` | 5 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_h_common` | 18 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_handler` | 3 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_handler_watcher` | 9 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_olp` | 22 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_proxy` | 12 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_server` | 22 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_simple_h` | 5 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `logger_std_h` | 16 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `logger_sup` | 4 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `net` | 24 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `net_adm` | 13 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `net_kernel` | 47 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `os` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_os/0` => `{unix,linux}` |
| `pg` | 34 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `pg2` | 2 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `prim_tty` | 39 | **LOAD-VERIFIED (BLOCKED: NIF)** | Decoded cleanly by `loader.rt`; depends on C NIF (`nif_error`/`load_nif`) |
| `prim_tty_sighandler` | 6 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `ram_file` | 20 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `raw_file_io` | 3 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `raw_file_io_compressed` | 21 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `raw_file_io_deflate` | 7 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `raw_file_io_delayed` | 26 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `raw_file_io_inflate` | 8 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `raw_file_io_list` | 21 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `rpc` | 37 | **LOAD-VERIFIED (BLOCKED: live dist/node)** | Decoded cleanly by `loader.rt`; depends on live Erlang distribution / `net_kernel` |
| `seq_trace` | 11 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `socket` | 101 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `standard_error` | 5 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `trace` | 13 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `user_drv` | 13 | **LOAD-VERIFIED (BLOCKED: OS/port/driver)** | Decoded cleanly by `loader.rt`; depends on OS/file/socket/TTY/zlib port driver |
| `user_sup` | 6 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
| `wrap_log_reader` | 7 | **LOAD-VERIFIED (unprobed pure Erlang)** | Decoded cleanly by `loader.rt`; pure Erlang bytecode, not yet individually runtime-probed |
