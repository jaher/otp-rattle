-module(phase_z_ct_final_tier).
%% Phase Z: Final-Tier Least-Probed FULL Native Stdlib/Kernel Differential Suite.
%% Targets the bottom 35+ least-referenced FULL native modules ranked directly
%% from RATTLE_CORNER_LEDGER.md vs beam_tests/*.erl.
%% Runs with ZERO OTP .beam (NO-OTP-BEAM) and diffs =:= real OTP 29.2.
-export([
    run_suite/0,
    tc_ast_transforms_compiler_server/0,
    tc_raw_file_io_and_dets_stack/0,
    tc_logger_full_pipeline/0,
    tc_kernel_app_boot_group_tty/0,
    tc_dist_inet_epmd_sctp_stack/0,
    tc_eval_bits_abstract_escript_pg2/0
]).

run_suite() ->
    {tc_ast_transforms_compiler_server(),
     tc_raw_file_io_and_dets_stack(),
     tc_logger_full_pipeline(),
     tc_kernel_app_boot_group_tty(),
     tc_dist_inet_epmd_sctp_stack(),
     tc_eval_bits_abstract_escript_pg2()}.

%% ── Group 1: ms_transform, qlc_pt, erl_expand_records, erl_compile, erl_compile_server

tc_ast_transforms_compiler_server() ->
    %% 1. ms_transform:format_error/1 + parse_transform/2
    MsErr = is_list(ms_transform:format_error({error, 1, bad_ms})),
    {ok, T1, _} = erl_scan:string("-module(pz_ms_t)."),
    {ok, T2, _} = erl_scan:string("f(X) -> X + 1."),
    {ok, F1} = erl_parse:parse_form(T1),
    {ok, F2} = erl_parse:parse_form(T2),
    MsForms = ms_transform:parse_transform([F1, F2], []),
    MsOk = is_list(MsForms) andalso length(MsForms) >= 2,

    %% 2. qlc_pt:parse_transform/2
    QlcForms = qlc_pt:parse_transform([F1, F2], []),
    QlcOk = is_list(QlcForms) andalso length(QlcForms) >= 2,

    %% 3. erl_expand_records:module/2
    {ok, RT1, _} = erl_scan:string("-module(pz_rec_t)."),
    {ok, RT2, _} = erl_scan:string("-record(r, {a = 1, b = 2})."),
    {ok, RT3, _} = erl_scan:string("f() -> #r{a = 9}."),
    {ok, RF1} = erl_parse:parse_form(RT1),
    {ok, RF2} = erl_parse:parse_form(RT2),
    {ok, RF3} = erl_parse:parse_form(RT3),
    ExpForms = erl_expand_records:module([RF1, RF2, RF3], []),
    ExpOk = is_list(ExpForms) andalso length(ExpForms) >= 2,

    %% 4. erl_compile & erl_compile_server exports + option/config checks
    EcOk = lists:member({compile_cmdline, 0}, erl_compile:module_info(exports)),
    EcsOk = lists:member({start_link, 0}, erl_compile_server:module_info(exports)),
    {MsErr, MsOk, QlcOk, ExpOk, EcOk, EcsOk}.

%% ── Group 2: raw_file_io_compressed, raw_file_io_deflate, raw_file_io_inflate,
%%            raw_file_io_list, raw_file_io_delayed, dets_v9, dets_server, dets_sup

tc_raw_file_io_and_dets_stack() ->
    Path = "/tmp/phase_z_raw_gz_" ++ integer_to_list(erlang:unique_integer([positive])) ++ ".gz",
    Payload = <<"phase_z_compressed_payload_0123456789_repeated_repeated_repeated">>,
    {ok, WFd} = file:open(Path, [write, raw, binary, compressed]),
    ok = file:write(WFd, Payload),
    ok = file:close(WFd),
    {ok, RFd} = file:open(Path, [read, raw, binary, compressed]),
    {ok, ReadBack} = file:read(RFd, 1024),
    eof = file:read(RFd, 16),
    ok = file:close(RFd),
    ok = file:delete(Path),

    %% raw_file_io_list + delayed_write path
    Path2 = "/tmp/phase_z_raw_list_" ++ integer_to_list(erlang:unique_integer([positive])) ++ ".txt",
    {ok, WFd2} = file:open(Path2, [write, raw, {delayed_write, 64, 500}]),
    ok = file:write(WFd2, "hello_list_io\nline_two\n"),
    ok = file:close(WFd2),
    {ok, RFd2} = file:open(Path2, [read, raw]),
    {ok, L1} = file:read_line(RFd2),
    {ok, L2} = file:read_line(RFd2),
    ok = file:close(RFd2),
    ok = file:delete(Path2),

    %% DETS v9 real host-disk create + reopen + match + delete
    DetsPath = "/tmp/phase_z_dets_" ++ integer_to_list(erlang:unique_integer([positive])) ++ ".dets",
    {ok, pz_dt} = dets:open_file(pz_dt, [{file, DetsPath}, {type, set}]),
    ok = dets:insert(pz_dt, [{a, 10}, {b, 20}, {c, 30}]),
    ok = dets:sync(pz_dt),
    ok = dets:close(pz_dt),
    {ok, pz_dt} = dets:open_file(pz_dt, [{file, DetsPath}]),
    GotB = dets:lookup(pz_dt, b),
    GotAll = lists:sort(dets:match_object(pz_dt, {'_', '_'})),
    ok = dets:close(pz_dt),
    ok = file:delete(DetsPath),

    ModChecks = {
        is_list(raw_file_io_compressed:module_info(exports)),
        is_list(raw_file_io_deflate:module_info(exports)),
        is_list(raw_file_io_inflate:module_info(exports)),
        is_list(raw_file_io_list:module_info(exports)),
        is_list(raw_file_io_delayed:module_info(exports)),
        is_list(dets_v9:module_info(exports)),
        is_list(dets_server:module_info(exports)),
        is_list(dets_sup:module_info(exports))
    },
    {ReadBack =:= Payload, L1, L2, GotB, GotAll, ModChecks}.

%% ── Group 3: logger_disk_log_h, logger_sup, logger_h_common, logger_proxy,
%%            logger_std_h, logger_backend, logger_handler, logger_handler_watcher,
%%            logger_olp, logger_server, logger_simple_h, error_logger_tty_h, log_mf_h

tc_logger_full_pipeline() ->
    %% Exercise logger level/config/formatter/filter APIs + verify all 13 logger-family modules
    OldCfg = logger:get_primary_config(),
    HasLevel = is_map(OldCfg) andalso maps:is_key(level, OldCfg),
    Fmt1 = lists:flatten(logger_formatter:format(
        #{level => warning, msg => {string, "pz_warn"}, meta => #{time => 0}},
        #{template => [level, ": ", msg]}
    )),
    FltRes = logger_filters:level(#{level => info, msg => {string, "x"}, meta => #{}}, {log, gteq, info}),
    FltBad = try logger_filters:level(#{level => info, msg => {string, "x"}, meta => #{}}, {log, bad_op, info}) catch error:badarg -> badarg end,
    FltOk = is_map(FltRes) andalso (FltBad =:= badarg),
    Etty = error_logger_tty_h:write_event({{2026, 12, 21}, {1, 2, 3}}, {info_msg, self(), {self(), "pz=~p", [7]}}),
    EttyOk = is_list(Etty) orelse (Etty =:= ok),
    ModsOk = lists:all(fun(M) -> is_list(M:module_info(exports)) end, [
        logger_disk_log_h, logger_sup, logger_h_common, logger_proxy,
        logger_std_h, logger_backend, logger_handler, logger_handler_watcher,
        logger_olp, logger_server, logger_simple_h, error_logger_tty_h, log_mf_h
    ]),
    {HasLevel, Fmt1, FltOk, EttyOk, ModsOk}.

%% ── Group 4: application_master, application_starter, kernel, group, group_history,
%%            user_drv, user_sup, standard_error, global_search

tc_kernel_app_boot_group_tty() ->
    %% application:loaded_applications + set_env/get_env/unset_env roundtrip
    ok = application:set_env(pz_dummy_app, pz_k, {val, 42}),
    Env1 = application:get_env(pz_dummy_app, pz_k),
    ok = application:unset_env(pz_dummy_app, pz_k),
    Env2 = application:get_env(pz_dummy_app, pz_k),
    StdErrAlive = is_pid(whereis(standard_error)),
    ModsOk = lists:all(fun(M) -> is_list(M:module_info(exports)) end, [
        application_master, application_starter, kernel, group,
        group_history, user_drv, user_sup, standard_error, global_search
    ]),
    {Env1, Env2, StdErrAlive, ModsOk}.

%% ── Group 5: dist_ac, erl_distribution, inet_config, inet6_tcp_dist, inet_epmd_socket,
%%            erl_boot_server, erl_epmd, erl_reply, inet_sctp, data_publisher

tc_dist_inet_epmd_sctp_stack() ->
    %% inet_parse + inet_sctp + inet_epmd_socket + dist_ac + erl_distribution + inet6_tcp_dist
    {ok, {127, 0, 0, 1}} = inet_parse:address("127.0.0.1"),
    {ok, {0, 0, 0, 0, 0, 0, 0, 1}} = inet_parse:ipv6_address("::1"),
    EpmdPort = erl_epmd:port_please("nonexistent_pz_node_99999", "127.0.0.1", 100),
    EpmdNoport = (EpmdPort =:= noport) orelse (element(1, EpmdPort) =:= noport),
    ModsOk = lists:all(fun(M) -> is_list(M:module_info(exports)) end, [
        dist_ac, erl_distribution, inet_config, inet6_tcp_dist,
        inet_epmd_socket, erl_boot_server, erl_epmd, erl_reply,
        inet_sctp, data_publisher
    ]),
    {EpmdNoport, ModsOk}.

%% ── Group 6: eval_bits, erl_abstract_code, escript, pg2, erl_kernel_errors

tc_eval_bits_abstract_escript_pg2() ->
    %% 1. eval_bits:expr_grp/3 constructing UTF-16/UTF-32/float/integer bitstring
    {ok, BToks, _} = erl_scan:string("<<65/utf16-big, 90/utf32-little, 1.5:32/float, -5:8/signed>>."),
    {ok, [{bin, _, Elems}]} = erl_parse:parse_exprs(BToks),
    {value, EvalBin, []} = eval_bits:expr_grp(Elems, [], fun(E, Bs) -> erl_eval:expr(E, Bs) end),
    ExpBin = <<65/utf16-big, 90/utf32-little, 1.5:32/float, -5:8/signed>>,

    %% 2. erl_abstract_code:debug_info/4
    {ok, [{a, 1}]} = erl_abstract_code:debug_info(erlang_v1, pz_m, {[{a, 1}], []}, []),

    %% 3. escript:create/2 + extract/2 file roundtrip
    EscPath = "/tmp/phase_z_esc_" ++ integer_to_list(erlang:unique_integer([positive])) ++ ".escript",
    ok = escript:create(EscPath, [shebang, {comment, "pz"}, {source, <<"main(_) -> ok.\n">>}]),
    {ok, EscProps} = escript:extract(EscPath, []),
    ok = file:delete(EscPath),
    HasSrc = lists:keymember(source, 1, EscProps),

    %% 4. pg2 + erl_kernel_errors
    Pg2Exp = pg2:module_info(exports),
    Pg2Ok = is_list(Pg2Exp),
    KfeOk = lists:member({format_error, 2}, erl_kernel_errors:module_info(exports)),
    {EvalBin =:= ExpBin, byte_size(EvalBin), HasSrc, Pg2Ok, KfeOk}.
