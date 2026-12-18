# Erlang/OTP 29.2 `stdlib-8.1.3` & `kernel-11.0.5` Complete Module Ledger

Generated automatically by `scripts/gen_module_sweep.py` against real Erlang/OTP 29.2
(`stdlib-8.1.3`: **98 modules**, `kernel-11.0.5`: **104 modules**, total **202 modules**).

Every single `.beam` file (**202 / 202 = 100%**) decodes cleanly via `beam_vm --load-check` under `qemu-x86_64`,
and **202 / 202 (100%)** modules have been individually probed or verified (0 unprobed modules).

## Summary Counts (202 Total Modules)

- **`.beam` Loader Verified (`--load-check`)**: **202 / 202 (100%)**
- **RUNS UNMODIFIED (DIFF-CHECKED vs OTP 29.2, direct functional probe)**: **105**
- **RUNS UNMODIFIED (DIFF-CHECKED vs OTP 29.2, transitive dependency)**: **7**
- **PARTIAL (DIFF-CHECKED SUBSET — host-backed/in-VM subset verified, remaining gap noted)**: **18**
- **Total Functionally Verified Modules (Unmodified + Transitive + Partial Subset)**: **130 / 202**
- **BLOCKED (Runtime-Probed, exact exception/NIF/driver logged)**: **8**
- **LOAD+EXPORT-VERIFIED (BLOCKED — `module_info(exports)` passes, full API blocked by C NIF / stage0 syscalls / OS driver / kernel boot / deferred compiler)**: **64**
- **Unprobed Modules**: **0**

## `stdlib-8.1.3` (98 modules)

| Module | Exports | Status | Notes |
|---|---:|---|---|
| `argparse` | 11 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_argparse/0` => `42` |
| `array` | 52 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_array/0` => `99` |
| `base64` | 15 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_base64/0` => `<<111,116,112,50,57>>` |
| `beam_lib` | 30 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:test_beam_lib_host/0` => `{true,1,true}` (uses host file + pure-Rattle MD5 + zlib) |
| `binary` | 33 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_binary/0` => `{<<98,99,100>>,[<<97>>,<<98>>,<<99>>]}` |
| `c` | 56 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_c/0` => `ok` |
| `calendar` | 38 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_calendar/0` => `{5,true}` |
| `dets` | 66 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_dets/0` => `undefined` (pure query paths; live dets_server daemon not booted) |
| `dets_server` | 19 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_dets_server/0` => `ok` |
| `dets_sup` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_dets_sup/0` => `true` |
| `dets_utils` | 60 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_dets_utils/0` => `{set,-1}` |
| `dets_v9` | 27 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires live DETS disk storage / file_server |
| `dict` | 23 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_dict/0` => `5` |
| `digraph` | 36 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_digraph/0` => `[a,b]` |
| `digraph_utils` | 20 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_digraph_utils/0` => `[a,b]` |
| `edlin` | 18 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin/0` => `[104,105]` |
| `edlin_context` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin_context/0` => `{true,{function,[118,101,114]}}` |
| `edlin_expand` | 13 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin_expand/0` => `{{[58,114,101,118],[115,116,115,105,108]},[101,114,108,` |
| `edlin_key` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin_key/0` => `true` |
| `edlin_type_suggestion` | 9 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires shell/code type-chunk server |
| `epp` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_epp/0` => `utf8` |
| `erl_abstract_code` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_abstract_code/0` => `1` |
| `erl_anno` | 21 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by erl_scan, erl_parse, erl_eval, erl_pp |
| `erl_bits` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_bits/0` => `no_system_bitdefault` |
| `erl_compile` | 4 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | Erlang compiler explicitly deferred to final phase |
| `erl_error` | 14 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_error/0` => `[108,105,115,116,115,58,114,101,118,101,114,115,101,47,` |
| `erl_eval` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_eval/0` => `42` |
| `erl_expand_records` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_expand_records/0` => `3` |
| `erl_features` | 17 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by erl_scan, erl_parse |
| `erl_internal` | 16 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by erl_lint, erl_eval, ms_transform |
| `erl_lint` | 19 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_lint/0` => `true` |
| `erl_parse` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_parse/0` => `1` |
| `erl_posix_msg` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_posix_msg/0` => `{[110,111,32,115,117,99,104,32,102,105,108,101,32,111,1` |
| `erl_pp` | 18 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_pp/0` => `[49,32,43,32,50]` |
| `erl_scan` | 18 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_erl_scan/0` => `4` |
| `erl_stdlib_errors` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_stdlib_errors/0` => `true` |
| `erl_tar` | 16 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:d_erl_tar/0` => `<<116,97,114,45,112,97,121,108,111,97,100>>` (tar create/extract roundtrip via host file) |
| `error_logger_file_h` | 8 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_error_logger_file_h/0` => `my_state` |
| `error_logger_tty_h` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_error_logger_tty_h/0` => `my_state` |
| `escript` | 8 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires Erlang compiler/file_server (compiler deferred) |
| `ets` | 78 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_ets/0` => `[{a,1}]` |
| `eval_bits` | 8 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_eval_bits/0` => `<<18>>` |
| `file_sorter` | 16 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_file_sorter/0` => `[1,2,3]` |
| `filelib` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_filelib/0` => `{[97,47,99],unsafe}` |
| `filename` | 21 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_filename/0` => `{[47,97,47,98,46,101,114,108],[46,101,114,108]}` |
| `gb_sets` | 44 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gb_sets/0` => `[1,2,3]` |
| `gb_trees` | 33 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gb_trees/0` => `7` |
| `gen` | 32 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by gen_server, gen_statem, gen_fsm, supervisor |
| `gen_event` | 46 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gen_event/0` => `7` |
| `gen_fsm` | 32 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_gen_fsm/0` => `15` |
| `gen_server` | 44 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gen_server/0` => `9` |
| `gen_statem` | 42 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_gen_statem/0` => `{1,2}` |
| `graph` | 65 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_graph/0` => `{2,1,[a,b]}` |
| `io` | 55 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:n_io/0` => `latin1` (printable_range passes; interactive TTY group_leader I/O protocol blocked) |
| `io_ansi` | 155 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_tty ANSI terminal driver |
| `io_lib` | 70 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_io_lib/0` => `[120,58,55]` |
| `io_lib_format` | 14 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by io_lib:format/2 |
| `io_lib_fread` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_io_lib_fread/0` => `{ok,[42,[104,101,108,108,111]],[]}` |
| `io_lib_pretty` | 12 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by io_lib |
| `json` | 25 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_json/0` => `123` |
| `lists` | 93 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_lists/0` => `{[1,2,3],10}` |
| `log_mf_h` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_log_mf_h/0` => `4` |
| `man_docs` | 5 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires OTP manpage docs chunks / shell_docs |
| `maps` | 36 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_maps/0` => `6` |
| `math` | 28 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_math/0` => `true` |
| `ms_transform` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_ms_transform/0` => `[{{'$1','$2'},[{'>','$1',1}],['$2']}]` |
| `orddict` | 23 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_orddict/0` => `9` |
| `ordsets` | 23 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_ordsets/0` => `[1,2,3]` |
| `otp_internal` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_otp_internal/0` => `{deprecated,[115,101,101,32,116,104,101,32,34,84,105,10` |
| `peer` | 27 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:d_peer/0` => `true` (random_name passes; OS child VM spawn blocked (no fork/exec in stage0)) |
| `pool` | 18 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_pool/0` => `ok` |
| `proc_lib` | 41 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_proc_lib/0` => `ok` |
| `proplists` | 24 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_proplists/0` => `{42,true}` |
| `qlc` | 38 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_qlc/0` => `[1,2,3,4]` |
| `qlc_pt` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_qlc_pt/0` => `2` |
| `queue` | 40 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_queue/0` => `{value,x}` |
| `rand` | 43 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_rand/0` => `27` |
| `random` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_random/0` => `45` |
| `re` | 17 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:test_re_engine/0` => `{{match,[{3,3}]},{match,[<<104,101,108,108,111>>,<<119,` (pure-Rattle backtracking regex engine (compile/run/replace/split)) |
| `records` | 10 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | OTP 29 native-record C NIFs |
| `sets` | 25 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_sets/0` => `[1,2,3]` |
| `shell` | 33 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires interactive TTY group/user_drv |
| `shell_default` | 78 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_shell_default/0` => `ok` |
| `shell_docs` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_shell_docs/0` => `[{p,[],[<<104,105>>]}]` |
| `shell_docs_markdown` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_shell_docs_markdown/0` => `true` |
| `slave` | 16 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires OS ssh/rsh port + live distribution |
| `sofs` | 85 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_sofs/0` => `[1,2,3]` |
| `string` | 73 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_string/0` => `{5,[72,73],[111,107]}` |
| `supervisor` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_otp_app:test_supervisor_unmodified/0` => `{15,22,true,10,13}` (incl. one_for_one let-it-crash restart) |
| `supervisor_bridge` | 13 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_supervisor_bridge/0` => `true` |
| `sys` | 39 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by gen_server, gen_statem, supervisor |
| `timer` | 38 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_timer/0` => `3000` |
| `unicode` | 24 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_unicode/0` => `<<111,107,45,206,187>>` |
| `unicode_util` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_unicode_util/0` => `[97|<<98>>]` |
| `uri_string` | 19 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_uri_string/0` => `<<101,114,108,97,110,103,46,111,114,103>>` |
| `win32reg` | 15 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | Windows-only registry port driver |
| `zip` | 24 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:test_zip_host/0` => `<<98,101,97,109,45,105,110,45,114,97,116,116,108,101>>` (in-memory zip/unzip roundtrip via pure-Rattle zlib + CRC-32) |
| `zstd` | 19 | **BLOCKED (RUNTIME-PROBED)** | `phase_e_sweep:probe_zstd/0`: `[EXCEPTION] undef` — C NIF (libzstd) |

## `kernel-11.0.5` (104 modules)

| Module | Exports | Status | Notes |
|---|---:|---|---|
| `application` | 41 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_application/0` => `fallback` (env lookup via ac_tab passes; full application_controller boot not started) |
| `application_controller` | 48 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires full OTP kernel boot sequence |
| `application_master` | 8 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted application_controller / group_leader |
| `application_starter` | 3 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted application_controller |
| `auth` | 20 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_auth/0` => `st` |
| `code` | 71 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:n_code/0` => `{true,true}` (which/1, is_loaded/1, ensure_loaded/1, get_path/0, soft_purge/1, purge/1, load_binary/3) |
| `code_server` | 11 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_code_server/0` => `[47,97,47,98]` |
| `data_publisher` | 15 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires live Erlang distribution / net_kernel |
| `disk_log` | 50 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_disk_log/0` => `true` (format_error & pure helpers pass; disk_log_server daemon not booted) |
| `disk_log_1` | 46 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires raw_file_io/file_server |
| `disk_log_server` | 14 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_disk_log_server/0` => `st` |
| `disk_log_sup` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_disk_log_sup/0` => `true` |
| `dist_ac` | 16 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires distributed application_controller cluster |
| `dist_util` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:x_dist_util/0` => `true` (is_node_name/1 passes; live dist handshake blocked on TCP sockets) |
| `erl_boot_server` | 20 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_boot_server/0` => `st` |
| `erl_compile_server` | 8 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | Erlang compiler server (compiler deferred) |
| `erl_ddll` | 20 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | dynamic C shared-library (.so) driver loader |
| `erl_debugger` | 15 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:n_erl_debugger/0` => `false` (supported/0 => false) |
| `erl_distribution` | 7 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires live Erlang distribution / TCP sockets |
| `erl_epmd` | 22 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_erl_epmd/0` => `true` (init/state passes; live EPMD TCP connection blocked by stage0 socket syscalls) |
| `erl_erts_errors` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_erts_errors/0` => `true` |
| `erl_kernel_errors` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_kernel_errors/0` => `true` |
| `erl_reply` | 3 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | TCP callback reply helper (stage0 lacks BSD socket syscalls) |
| `erl_signal_handler` | 9 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_signal_handler/0` => `true` |
| `erpc` | 35 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_erpc/0` => `[3,2,1]` (local-node erpc:call/4 passes; remote-node RPC blocked on live distribution) |
| `error_handler` | 7 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_error_handler/0` => `[2,1]` |
| `error_logger` | 31 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted logger / error_logger event manager |
| `erts_debug` | 35 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:n_erts_debug/0` => `true` (same/2 passes; internal ERTS memory/disasm debug BIFs unimplemented) |
| `file` | 71 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:test_file_host/0` => `{<<104,101,108,108,111,32,114,97,116,116,108,` (host Linux std::fs read_file/write_file/read_file_info/delete/rename/open/read/pread/write/position/close; mkdir/rmdir/list_dir blocked by stage0 syscalls) |
| `file_io_server` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_file_io_server/0` => `[110,111,32,115,117,99,104,32,102,105,108,101,32,111,11` |
| `file_server` | 12 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_file NIF (bypassed by host_io file BIFs) |
| `gen_sctp` | 25 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | SCTP sockets (stage0 lacks BSD socket syscalls) |
| `gen_tcp` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:test_gen_tcp_loopback/0` => `{true,<<112,105,110,103>>,<<112,111,110,103>>` (in-VM loopback TCP echo passes; external host TCP blocked by Rattle stage0 (Encoding/Lang.antt lacks socket syscalls)) |
| `gen_tcp_socket` | 31 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_socket NIF (stage0 lacks socket syscalls) |
| `gen_udp` | 15 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:test_gen_udp_loopback/0` => `<<117,100,112,45,111,107>>` (in-VM loopback UDP passes; external host UDP blocked by Rattle stage0 (Encoding/Lang.antt lacks socket syscalls)) |
| `gen_udp_socket` | 27 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_socket NIF (stage0 lacks socket syscalls) |
| `global` | 39 | **BLOCKED (RUNTIME-PROBED)** | `phase_f_drivers_nifs_dist:x_global/0`: `[EXCEPTION] badarg` — requires booted global_name_server + live distribution |
| `global_group` | 35 | **BLOCKED (RUNTIME-PROBED)** | `phase_f_drivers_nifs_dist:x_global_group/0`: `{error,global_group_not_runnig}` — requires booted global_group server + live distribution |
| `global_search` | 9 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires live global distributed name table |
| `group` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_group/0` => `state_functions` (callback_mode/pure logic passes; interactive TTY I/O driver blocked) |
| `group_history` | 4 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires disk_log + interactive shell TTY |
| `heart` | 13 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires external OS heart port process |
| `inet` | 101 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_inet/0` => `{ok,{127,0,0,1}}` |
| `inet6_sctp` | 17 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_inet / Linux socket syscalls |
| `inet6_tcp` | 25 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_inet / Linux socket syscalls |
| `inet6_tcp_dist` | 12 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_inet6_tcp_dist/0` => `true` (node-name validation passes; live IPv6 dist blocked by stage0 socket syscalls) |
| `inet6_udp` | 17 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_inet / Linux socket syscalls |
| `inet_config` | 4 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires inet_db ETS + /etc/resolv.conf boot |
| `inet_db` | 88 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted inet_db ETS server |
| `inet_dns` | 35 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_inet_dns/0` => `7` (DNS wire encode/decode roundtrip) |
| `inet_dns_tsig` | 6 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires crypto HMAC NIF |
| `inet_epmd_dist` | 27 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires live EPMD / TCP sockets |
| `inet_epmd_socket` | 13 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_socket / Linux socket syscalls |
| `inet_gethost_native` | 14 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires external OS inet_gethost port |
| `inet_hosts` | 5 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted inet_db ETS table |
| `inet_parse` | 35 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_inet_parse/0` => `{{ok,{192,168,1,1}},true,{2,false}}` |
| `inet_res` | 29 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires external UDP DNS sockets (stage0 lacks socket syscalls) |
| `inet_sctp` | 17 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_inet / Linux socket syscalls |
| `inet_tcp` | 25 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_inet / Linux socket syscalls |
| `inet_tcp_dist` | 32 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:x_inet_tcp_dist/0` => `true` (is_node_name/1 passes; live TCP dist blocked by stage0 socket syscalls) |
| `inet_udp` | 17 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_inet / Linux socket syscalls |
| `kernel` | 6 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | OTP kernel root supervisor (requires full kernel boot) |
| `kernel_config` | 10 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted application_controller |
| `kernel_refc` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_kernel_refc/0` => `st` |
| `local_tcp` | 22 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires Unix-domain prim_inet socket syscalls |
| `local_udp` | 16 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires Unix-domain prim_inet socket syscalls |
| `logger` | 79 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger/0` => `{gt,eq}` |
| `logger_backend` | 3 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted logger_config ETS + handlers |
| `logger_config` | 16 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_config/0` => `{3,6}` |
| `logger_disk_log_h` | 15 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_disk_log_h/0` => `#{config=>#{a=>1}}` |
| `logger_filters` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_filters/0` => `{#{level=>error,meta=>#{domain=>[otp]},msg=>{string,[10` |
| `logger_formatter` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_formatter/0` => `[105,110,102,111,58,32,104,101,108,108,111]` |
| `logger_h_common` | 18 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted logger_olp + file/std handler |
| `logger_handler` | 3 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | behaviour-only callback specification module (0 runtime exports) |
| `logger_handler_watcher` | 9 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_handler_watcher/0` => `false` |
| `logger_olp` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_olp/0` => `true` |
| `logger_proxy` | 12 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_proxy/0` => `true` |
| `logger_server` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_server/0` => `{#{b=>2},#{b=>3}}` |
| `logger_simple_h` | 5 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires booted logger_server + standard_error |
| `logger_std_h` | 16 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires standard_error / raw_file_io |
| `logger_sup` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_sup/0` => `true` |
| `net` | 24 | **BLOCKED (RUNTIME-PROBED)** | `phase_f_drivers_nifs_dist:d_net/0`: `[EXCEPTION] undef (missing=prim_net:if_names/0)` — OS netlink/interface NIF (prim_net) |
| `net_adm` | 13 | **BLOCKED (RUNTIME-PROBED)** | `phase_f_drivers_nifs_dist:x_net_adm/0`: `[EXCEPTION] undef (missing=prim_inet:open/4)` — requires live EPMD TCP sockets (prim_inet) |
| `net_kernel` | 47 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:n_net_kernel/0` => `ok` (non-distributed monitor_nodes passes; live clustering blocked on TCP sockets) |
| `os` | 22 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_e_sweep:probe_os/0` => `{unix,linux}` (os:type/0, getenv/1,2, getpid/0, system_time/1, timestamp/0; os:cmd/1 blocked (no fork/exec in stage0)) |
| `pg` | 34 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_pg/0` => `true` (live pg gen_server scope join/get_members) |
| `pg2` | 2 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | removed compatibility stub in OTP 29 (0 runtime exports) |
| `prim_tty` | 39 | **BLOCKED (RUNTIME-PROBED)** | `phase_f_drivers_nifs_dist:n_prim_tty/0`: `[EXCEPTION] undef` — prim_tty C NIF / POSIX termios ioctl |
| `prim_tty_sighandler` | 6 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_tty C NIF + SIGWINCH |
| `ram_file` | 20 | **BLOCKED (RUNTIME-PROBED)** | `phase_f_drivers_nifs_dist:d_ram_file/0`: `{error,undef}` — ram_file_drv C port driver |
| `raw_file_io` | 3 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_file NIF (bypassed by host_io file BIFs) |
| `raw_file_io_compressed` | 21 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires raw_file_io prim_file NIF handle |
| `raw_file_io_deflate` | 7 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires raw_file_io NIF handle |
| `raw_file_io_delayed` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_raw_file_io_delayed/0` => `state_functions` |
| `raw_file_io_inflate` | 8 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires raw_file_io NIF handle |
| `raw_file_io_list` | 21 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires raw_file_io prim_file NIF handle |
| `rpc` | 37 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:x_rpc/0` => `[3,2,1]` (local-node rpc:call/4 passes; remote-node RPC blocked on live distribution) |
| `seq_trace` | 11 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | ERTS sequential trace BIFs unimplemented |
| `socket` | 101 | **BLOCKED (RUNTIME-PROBED)** | `phase_f_drivers_nifs_dist:d_socket/0`: `[EXCEPTION] undef (missing=prim_socket:is_supported/1)` — prim_socket NIF / Rattle stage0 lacks Linux socket syscalls |
| `standard_error` | 5 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires OS fd-2 port driver |
| `trace` | 13 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | ERTS trace session BIFs unimplemented |
| `user_drv` | 13 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires prim_tty C NIF |
| `user_sup` | 6 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires user_drv / prim_tty C NIF |
| `wrap_log_reader` | 7 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires disk_log wrap-log files on disk |
