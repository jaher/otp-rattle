# Erlang/OTP 29.2 `stdlib-8.1.3` & `kernel-11.0.5` Complete Module Ledger

Generated automatically by `scripts/gen_module_sweep.py` against real Erlang/OTP 29.2
(`stdlib-8.1.3`: **98 modules**, `kernel-11.0.5`: **104 modules**, total **202 modules**).

Every single `.beam` file (**202 / 202 = 100%**) decodes cleanly via `beam_vm --load-check` under `qemu-x86_64`,
and **202 / 202 (100%)** modules have been individually probed or verified (0 unprobed modules).

## Summary Counts (202 Total Modules)

- **`.beam` Loader Verified (`--load-check`)**: **202 / 202 (100%)**
- **RUNS UNMODIFIED (DIFF-CHECKED vs OTP 29.2, direct functional probe)**: **123**
- **RUNS UNMODIFIED (DIFF-CHECKED vs OTP 29.2, transitive dependency)**: **11**
- **PARTIAL (DIFF-CHECKED SUBSET — host-backed/in-VM subset verified, remaining gap noted)**: **51**
- **Total Functionally Verified Modules (Unmodified + Transitive + Partial Subset)**: **185 / 202**
- **BLOCKED (Runtime-Probed, exact exception/NIF/driver logged)**: **0**
- **LOAD+EXPORT-VERIFIED (BLOCKED — `module_info(exports)` passes, full API blocked by C NIF / stage0 syscalls / OS driver / kernel boot / deferred compiler)**: **17**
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
| `dets` | 66 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_h_blocked_and_partial:h_dets_full_persistence/0` => `{[{a,10}],[{d,40}],[],[{a,10},{c,30},{d,40}],[[a,10],[c` (live booted dets_sup + dets_server + dets_v9 full persistence, reopen, delete, foldl, match, select on host disk) |
| `dets_server` | 19 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_dets_server/0` => `ok` |
| `dets_sup` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_dets_sup/0` => `true` |
| `dets_utils` | 60 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_dets_utils/0` => `{set,-1}` |
| `dets_v9` | 27 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_h_blocked_and_partial:h_dets_full_persistence/0` => `{[{a,10}],[{d,40}],[],[{a,10},{c,30},{d,40}],[[a,10],[c` (live DETS v9 host-disk creation, insert/insert_new, close, reopen, lookup, delete, foldl, match, select) |
| `dict` | 23 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_dict/0` => `5` |
| `digraph` | 36 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_digraph/0` => `[a,b]` |
| `digraph_utils` | 20 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_digraph_utils/0` => `[a,b]` |
| `edlin` | 18 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin/0` => `[104,105]` |
| `edlin_context` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin_context/0` => `{true,{function,[118,101,114]}}` |
| `edlin_expand` | 13 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin_expand/0` => `{{[58,114,101,118],[115,116,115,105,108]},[101,114,108,` |
| `edlin_key` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_edlin_key/0` => `true` |
| `edlin_type_suggestion` | 9 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_h_blocked_and_partial:h_edlin_type_suggestion/0` => `{[],[none],true}` (get_atoms/3, get_arity/3, print_type/3) |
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
| `erl_tar` | 16 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:d_erl_tar/0` => `<<116,97,114,45,112,97,121,108,111,97,100>>` (tar create/extract roundtrip via host file + arbitrary-width BigInt bit-syntax) |
| `error_logger_file_h` | 8 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_error_logger_file_h/0` => `my_state` |
| `error_logger_tty_h` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_error_logger_tty_h/0` => `my_state` |
| `escript` | 8 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires Erlang compiler/escript runner (compiler deferred) |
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
| `io` | 55 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_io_protocol/0` => `{<<104,101,108,108,111,32,110,61,52,50,10>>,[` (full io_request/io_reply group_leader protocol (put_chars/format/nl/get_line/eof) + printable_range/0 pass; host TTY user_drv blocked by stage0 termios) |
| `io_ansi` | 155 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_io_ansi/0` => `{<<27,91,51,49,109>>,<<27,91,51,50,109>>,<<27,91,51,56,` (unmodified ANSI color/escape formatting over prim_tty) |
| `io_lib` | 70 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_io_lib/0` => `[120,58,55]` |
| `io_lib_format` | 14 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by io_lib:format/2 |
| `io_lib_fread` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_io_lib_fread/0` => `{ok,[42,[104,101,108,108,111]],[]}` |
| `io_lib_pretty` | 12 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by io_lib |
| `json` | 25 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_json/0` => `123` |
| `lists` | 93 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_lists/0` => `{[1,2,3],10}` |
| `log_mf_h` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_log_mf_h/0` => `4` |
| `man_docs` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_h_blocked_and_partial:h_man_docs/0` => `{true,true}` (EEP-48 docs_v1 -> roff manpage generation) |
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
| `records` | 10 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_records/0` => `{demo_m,point,true,[x,y],10,20,99}` (OTP 29 native records create/4, get/2, update/4, get_module/1, get_name/1, is_exported/1, get_field_names/1; compiler-emitted definitions deferred with compiler) |
| `sets` | 25 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_sets/0` => `[1,2,3]` |
| `shell` | 33 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_shell_pure/0` => `{{false,[]},{false,[]},true}` (local_allowed/3, non_local_allowed/3, strings/1, catch_exception/1 pass; interactive TTY REPL blocked by stage0 termios) |
| `shell_default` | 78 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_shell_default/0` => `ok` |
| `shell_docs` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_shell_docs/0` => `[{p,[],[<<104,105>>]}]` |
| `shell_docs_markdown` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_shell_docs_markdown/0` => `true` |
| `slave` | 16 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires OS ssh/rsh port (no fork/exec in stage0) + external distribution |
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
| `zstd` | 19 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_zstd_deep/0` => `{true,<<102,114,97,109,101,49,43,102,114,97,1` (pure-Rattle RFC 8878 empty/short/RLE encode + full Raw/RLE/Compressed (FSE+Huffman+LZ77) decode verified against real OTP 29.2 libzstd compressed frame + multi-frame + streaming API; custom dicts & compressed-block encoding unimplemented) |

## `kernel-11.0.5` (104 modules)

| Module | Exports | Status | Notes |
|---|---:|---|---|
| `application` | 41 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_h_blocked_and_partial:h_application_full_lifecycle/0` => `{true,false}` (full OTP application behaviour load/start/start_phases/get_env/set_env/unset_env/get_key/which_applications/stop/unload) |
| `application_controller` | 48 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_h_blocked_and_partial:h_application_full_lifecycle/0` => `{true,false}` (live application_controller:start/1 + full OTP application load/start/start_phases/env/stop/unload) |
| `application_master` | 8 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by application_controller -> application_master:start_link/2 & stop/1 (phase_h_blocked_and_partial:h_application_full_lifecycle) |
| `application_starter` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by application_master -> application_starter:start/3 via {start_phases, [{boot_phase, []}]} (phase_h_blocked_and_partial:h_application_full_lifecycle) |
| `auth` | 20 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_auth/0` => `st` |
| `code` | 71 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:n_code/0` => `{true,true}` (which/1, is_loaded/1, ensure_loaded/1, get_path/0, soft_purge/1, purge/1, load_binary/3) |
| `code_server` | 11 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_code_server/0` => `[47,97,47,98]` |
| `data_publisher` | 15 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_data_publisher/0` => `true` (behaviour callbacks verified; live multi-node cluster publishing blocked by stage0) |
| `disk_log` | 50 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_disk_log_live/0` => `[{msg,1},{msg,2}]` (live booted disk_log_sup + disk_log_server + disk_log_1 host-disk logging & chunking) |
| `disk_log_1` | 46 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_disk_log_live/0` => `[{msg,1},{msg,2}]` (live booted disk_log + disk_log_1 host-disk logging & chunk reading) |
| `disk_log_server` | 14 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_disk_log_server/0` => `st` |
| `disk_log_sup` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_disk_log_sup/0` => `true` |
| `dist_ac` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_dist_ac/0` => `ok` (dist_ac:init/1 passes; multi-node distributed application failover blocked by stage0) |
| `dist_util` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:x_dist_util/0` => `true` (is_node_name/1 passes; external live dist handshake blocked on stage0 TCP sockets) |
| `erl_boot_server` | 20 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_boot_server/0` => `st` |
| `erl_compile_server` | 8 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | Erlang compiler server (compiler deferred) |
| `erl_ddll` | 20 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | dynamic C shared-library (.so) driver loader |
| `erl_debugger` | 15 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_drivers_nifs_dist:n_erl_debugger/0` => `false` (supported/0 => false) |
| `erl_distribution` | 7 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_erl_distribution/0` => `true` (supervisor init/1 passes; external multi-host TCP distribution blocked by stage0 (2-node in-VM ETF loopback verified in g_two_node_dist_rattle)) |
| `erl_epmd` | 22 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_erl_epmd/0` => `true` (init/state passes; live EPMD TCP connection blocked by stage0 socket syscalls) |
| `erl_erts_errors` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_erts_errors/0` => `true` |
| `erl_kernel_errors` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_kernel_errors/0` => `true` |
| `erl_reply` | 3 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_erl_reply/0` => `<<104,101,108,108,111,95,114,101,112,108,121>` (unmodified erl_reply:reply/1 loopback TCP delivery passes; external host TCP blocked by stage0) |
| `erl_signal_handler` | 9 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_erl_signal_handler/0` => `true` |
| `erpc` | 35 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_erpc_deep/0` => `{[3,2,1],[{ok,256.000000}],60,4,ok}` (local-node erpc call/multicall/send_request/receive_response/wait_response/cast via erlang:spawn_request/5 pass; remote-host cluster RPC blocked by stage0) |
| `error_handler` | 7 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_error_handler/0` => `[2,1]` |
| `error_logger` | 31 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_error_logger_deep/0` => `{true,true,true}` (warning_map/0, get_format_depth/0, limit_term/1 pass; full booted error_logger event manager not started by default) |
| `erts_debug` | 35 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_erts_debug_deep/0` => `{true,false,true,true,true}` (same/2, flat_size/1, size/1, copy_shared/1 pass; low-level ERTS disasm/breakpoints unimplemented) |
| `file` | 71 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_file_deep/0` => `{true,<<108,105,110,101,49,10>>,<<108,105,110` (host Linux std::fs + getdents64 list_dir/list_dir_all/read_file/write_file/read_file_info/delete/rename/open/read/read_line/pread/write/pwrite/position/truncate/sync/close; mkdir/rmdir blocked by stage0 syscalls) |
| `file_io_server` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_file_io_server/0` => `[110,111,32,115,117,99,104,32,102,105,108,101,32,111,11` |
| `file_server` | 12 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_file_server/0` => `{<<102,114,111,109,45,102,105,108,101,45,115,` (live booted file_server_2 serving host read_file/write_file/delete + format_error; make_dir/del_dir blocked by stage0 syscalls) |
| `gen_sctp` | 25 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | SCTP kernel sockets (stage0 lacks BSD socket syscalls) |
| `gen_tcp` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_net_and_sockets_deep/0` => `ok` (in-VM loopback multi-chunk TCP streaming passes; external host TCP blocked by Rattle stage0 (Encoding/Lang.antt lacks socket syscalls)) |
| `gen_tcp_socket` | 31 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_gen_tcp_socket/0` => `handle_event_function` (callback_mode verified; external host socket backend blocked by stage0) |
| `gen_udp` | 15 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_net_and_sockets_deep/0` => `ok` (in-VM loopback multi-packet UDP queue passes; external host UDP blocked by Rattle stage0 (Encoding/Lang.antt lacks socket syscalls)) |
| `gen_udp_socket` | 27 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_gen_udp_socket/0` => `handle_event_function` (callback_mode verified; external host socket backend blocked by stage0) |
| `global` | 39 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_global_deep/0` => `{ok,trans_ok}` (live booted global_name_server register_name/re_register_name/whereis_name/registered_names/send/set_lock/del_lock/trans/unregister_name pass; multi-host cluster sync blocked by stage0) |
| `global_group` | 35 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_global_group/0` => `true` (live booted global_group registered_names passes; multi-host cluster sync blocked by stage0) |
| `global_search` | 9 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_global_search/0` => `{[],undefined}` (start(names|whereis, ...) + global_group cast/reply paths pass; multi-node cluster search blocked by stage0 TCP sockets) |
| `group` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_group/0` => `state_functions` (callback_mode/pure logic passes; interactive TTY I/O driver blocked) |
| `group_history` | 4 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_group_history/0` => `true` (group_history:load/0 passes; interactive shell TTY disk_log history persistence blocked by stage0 termios) |
| `heart` | 13 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires external OS heart port process (no fork/exec in stage0) |
| `inet` | 101 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_e_sweep:probe_inet/0` => `{ok,{127,0,0,1}}` |
| `inet6_sctp` | 17 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires SCTP Linux socket syscalls (not in stage0) |
| `inet6_tcp` | 25 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_inet6_tcp/0` => `{inet6,{0,0,0,0,0,0,0,1}}` (family/translate_ip verified; external host IPv6 TCP blocked by stage0 socket syscalls) |
| `inet6_tcp_dist` | 12 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_pure94:p_inet6_tcp_dist/0` => `true` (node-name validation passes; live IPv6 dist blocked by stage0 socket syscalls) |
| `inet6_udp` | 17 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_inet6_udp/0` => `{{0,0,0,0,0,0,0,1},{ok,80}}` (translate_ip/getserv verified; external host IPv6 UDP blocked by stage0 socket syscalls) |
| `inet_config` | 4 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_inet_config/0` => `true` (booted via inet_db:start_link() + do_load_resolv; external DNS servers blocked by stage0) |
| `inet_db` | 88 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_inet_db/0` => `{true,[97,98,99]}` (live booted inet_db gen_server (add_host/del_host/eq_domains/tolower)) |
| `inet_dns` | 35 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_inet_dns/0` => `7` (DNS wire encode/decode roundtrip) |
| `inet_dns_tsig` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_h_blocked_and_partial:h_inet_dns_tsig/0` => `[{sha256,ok,error},{sha,ok,error},{md5,ok,error}]` (TSIG sign/verify/tamper-reject across SHA-256, SHA-1, MD5 via pure-Rattle FIPS 180-4 & RFC 2104 HMAC) |
| `inet_epmd_dist` | 27 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_inet_epmd_dist/0` => `{{nodelay,true},ok}` (nodelay/0 + check_ip/2 pass; external EPMD TCP sockets blocked by stage0) |
| `inet_epmd_socket` | 13 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_inet_epmd_socket/0` => `ok` (supported/0 => ok over prim_socket; external host EPMD sockets blocked by stage0) |
| `inet_gethost_native` | 14 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires external OS inet_gethost port (no fork/exec in stage0) |
| `inet_hosts` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_inet_hosts/0` => `ok` (live inet_db host table lookup) |
| `inet_parse` | 35 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_inet_parse/0` => `{{ok,{192,168,1,1}},true,{2,false}}` |
| `inet_res` | 29 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires external UDP DNS sockets (stage0 lacks BSD socket syscalls) |
| `inet_sctp` | 17 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires SCTP Linux socket syscalls (not in stage0) |
| `inet_tcp` | 25 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_inet_tcp/0` => `<<105,116,99,112>>` (unmodified inet_tcp.beam loopback TCP echo over in-VM prim_inet; external host TCP blocked by stage0) |
| `inet_tcp_dist` | 32 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:x_inet_tcp_dist/0` => `true` (is_node_name/1 passes; external live TCP dist blocked by stage0 socket syscalls) |
| `inet_udp` | 17 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_inet_udp/0` => `<<105,117,100,112>>` (unmodified inet_udp.beam loopback UDP echo over in-VM prim_inet; external host UDP blocked by stage0) |
| `kernel` | 6 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_kernel/0` => `true` (kernel:init/1 root supervisor spec passes; full kernel supervision tree awaits TTY/heart/dist drivers) |
| `kernel_config` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_kernel_config/0` => `ok` (live kernel_config:init/1 over booted application_controller) |
| `kernel_refc` | 10 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_kernel_refc/0` => `st` |
| `local_tcp` | 22 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_local_tcp/0` => `{{local,<<47,116,109,112,47,97>>},{ok,0}}` (translate_ip/getserv verified; host Unix-domain sockets blocked by stage0 socket syscalls) |
| `local_udp` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_local_udp/0` => `{{local,<<47,116,109,112,47,98>>},{ok,0}}` (translate_ip/getserv verified; host Unix-domain sockets blocked by stage0 socket syscalls) |
| `logger` | 79 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger/0` => `{gt,eq}` |
| `logger_backend` | 3 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_logger_backend/0` => `ok` (log_allowed/3 dispatch passes; full kernel logger boot not started) |
| `logger_config` | 16 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_config/0` => `{3,6}` |
| `logger_disk_log_h` | 15 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_disk_log_h/0` => `#{config=>#{a=>1}}` |
| `logger_filters` | 6 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_filters/0` => `{#{level=>error,meta=>#{domain=>[otp]},msg=>{string,[10` |
| `logger_formatter` | 5 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_formatter/0` => `[105,110,102,111,58,32,104,101,108,108,111]` |
| `logger_h_common` | 18 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_logger_h_common/0` => `false` (filter_config/1 passes; full OLP handler daemon not booted) |
| `logger_handler` | 3 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | behaviour-only callback specification module (0 runtime exports) |
| `logger_handler_watcher` | 9 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_handler_watcher/0` => `false` |
| `logger_olp` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_olp/0` => `true` |
| `logger_proxy` | 12 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_proxy/0` => `true` |
| `logger_server` | 22 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_server/0` => `{#{b=>2},#{b=>3}}` |
| `logger_simple_h` | 5 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_logger_simple_h/0` => `simple` (adding_handler/1 passes; standard_error OS fd-2 driver not wired) |
| `logger_std_h` | 16 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_logger_std_h/0` => `h` (filter_config/1 passes; standard_error OS fd-2 driver not wired) |
| `logger_sup` | 4 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_logger_sup/0` => `true` |
| `net` | 24 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_net/0` => `{true,true,1,[108,111],true}` (real host /etc/hostname + /sys/class/net via stage0 getdents64 (gethostname/if_names/if_name2index/if_index2name/loopback getaddrinfo); external DNS/netlink blocked by stage0) |
| `net_adm` | 13 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_net_adm/0` => `true` (unmodified net_adm:localhost/0 over booted inet_db passes; live external EPMD TCP blocked by stage0) |
| `net_kernel` | 47 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_f_drivers_nifs_dist:n_net_kernel/0` => `ok` (monitor_nodes/start/stop/connect_node + in-VM 2-node ETF loopback (g_two_node_dist_rattle) pass; external multi-host TCP clustering blocked by stage0) |
| `os` | 22 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_os_deep/0` => `{[118,97,108,52,50],[118,97,108,52,50],false,` (os:putenv/2, getenv/0,1,2, unsetenv/1, perf_counter/0,1, set_signal/2, type/0; os:cmd/1 blocked (no fork/exec in stage0)) |
| `pg` | 34 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_pg/0` => `true` (live pg gen_server scope join/get_members) |
| `pg2` | 2 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | removed compatibility stub in OTP 29 (0 runtime exports) |
| `prim_tty` | 39 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_prim_tty/0` => `{1,2,4}` (Unicode width npwcwidth/sizeof_wchar/tinfo pass; interactive POSIX termios ioctl blocked by stage0 syscalls) |
| `prim_tty_sighandler` | 6 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_prim_tty_sighandler_deep/0` => `ok` (init/1 + handle_event/2 pass via os:set_signal/2; real OS SIGWINCH/SIGCONT signal delivery blocked by stage0) |
| `ram_file` | 20 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_file_and_server_deep/0` => `{true,ok}` (pure-Rattle in-memory file driver (open/read/write/pread/pwrite/ipread_s32bu_p32bu/copy/position/truncate/get_file/get_size/close); C ram_file_drv port driver replaced by in-VM implementation) |
| `raw_file_io` | 3 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_raw_file_io/0` => `<<114,97,119,45,98,105,110,97,114,121,45,105,111>>` (unmodified raw_file_io over host prim_file) |
| `raw_file_io_compressed` | 21 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_raw_file_io_compressed/0` => `<<103,122,105,112,32,118,105,97,32,114,97,119,95,102,10` (unmodified gzip write+read roundtrip over raw_file_io_deflate/inflate + zlib + prim_buffer) |
| `raw_file_io_deflate` | 7 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by raw_file_io:open/2 [write, compressed, binary] (phase_g_suite:g_raw_file_io_compressed) |
| `raw_file_io_delayed` | 26 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_f_pure94:p_raw_file_io_delayed/0` => `state_functions` |
| `raw_file_io_inflate` | 8 | **RUNS UNMODIFIED (DIFF-CHECKED, transitive)** | exercised unmodified by raw_file_io:open/2 [read, compressed, binary] (phase_g_suite:g_raw_file_io_compressed) |
| `raw_file_io_list` | 21 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_raw_file_io_list/0` => `[104,101,108,108,111]` (unmodified raw_file_io_list over host prim_file) |
| `rpc` | 37 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_h_blocked_and_partial:h_rpc_deep/0` => `{[1,2,3],18,true,[1,2,3],[3,3]}` (local-node rpc call/async_call/yield/pinfo/pmap/parallel_eval pass; remote-host cluster RPC blocked by stage0 external TCP sockets) |
| `seq_trace` | 11 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_seq_trace/0` => `{{label,77},{send,true},[]}` (per-process sequential trace token BIFs) |
| `socket` | 101 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_socket/0` => `{true,true,<<115,111,99,107,45,111,107>>}` (unmodified socket.beam loopback TCP open/bind/listen/connect/accept/send/recv/close over in-VM prim_socket; external host BSD sockets blocked by stage0) |
| `standard_error` | 5 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires OS fd-2 port driver / group_leader I/O protocol |
| `trace` | 13 | **PARTIAL (DIFF-CHECKED SUBSET)** | `phase_g_suite:g_trace/0` => `{{flags,[]},{flags,[send]},ok,true}` (trace session_create/process/info/delivered/session_destroy pass; live per-event VM trace emission unimplemented) |
| `user_drv` | 13 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires interactive prim_tty POSIX termios ioctl (not in stage0) |
| `user_sup` | 6 | **LOAD+EXPORT-VERIFIED (BLOCKED)** | requires interactive user_drv / prim_tty POSIX termios |
| `wrap_log_reader` | 7 | **RUNS UNMODIFIED (DIFF-CHECKED)** | `phase_g_suite:g_wrap_log_reader/0` => `[{wrap,1},{wrap,2}]` (live wrap disk_log + wrap_log_reader chunk reading) |
