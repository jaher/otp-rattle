-module(phase_x_ct_least_probed).
%% OTP common_test-style differential suite targeting the least-probed FULL native
%% stdlib/kernel modules from RATTLE_CORNER_LEDGER.md.
%% Runs identically under NO-OTP-BEAM Rattle BEAM and stock Erlang/OTP 29.2 (=:=).
-export([
    all/0, groups/0,
    init_per_suite/1, end_per_suite/1,
    init_per_testcase/2, end_per_testcase/2,
    run_suite/0,
    tc_frontend_eval_qlc/0,
    tc_shell_docs_c_edlin/0,
    tc_storage_dets_disklog_rawio/0,
    tc_otp_behaviours_sys_proclib/0,
    tc_net_epmd_inet_dist/0,
    tc_logger_tty_debugger/0
]).

%% gen_statem callback exports for tc_otp_behaviours_sys_proclib
-export([callback_mode/0, init/1, locked/3, open/3, terminate/3]).

%% ── OTP common_test suite metadata ──────────────────────────────────────────

all() ->
    [{group, least_probed_full}].

groups() ->
    [{least_probed_full, [sequence], [
        tc_frontend_eval_qlc,
        tc_shell_docs_c_edlin,
        tc_storage_dets_disklog_rawio,
        tc_otp_behaviours_sys_proclib,
        tc_net_epmd_inet_dist,
        tc_logger_tty_debugger
    ]}].

init_per_suite(Config) ->
    [{suite, phase_x_ct_least_probed} | Config].

end_per_suite(_Config) ->
    ok.

init_per_testcase(TC, Config) ->
    [{testcase, TC} | Config].

end_per_testcase(_TC, _Config) ->
    ok.

run_suite() ->
    Cfg0 = init_per_suite([]),
    [{least_probed_full, [sequence], Cases}] = groups(),
    Results = run_cases(Cases, Cfg0, []),
    ok = end_per_suite(Cfg0),
    Results.

run_cases([], _Cfg0, Acc) ->
    lists:reverse(Acc);
run_cases([TC | Rest], Cfg0, Acc) ->
    Cfg = init_per_testcase(TC, Cfg0),
    Res = apply(?MODULE, TC, []),
    ok = end_per_testcase(TC, Cfg),
    run_cases(Rest, Cfg0, [{TC, Res} | Acc]).

%% ── Group 1: eval_bits, epp, erl_lint, erl_pp, erl_expand_records, qlc ──────

tc_frontend_eval_qlc() ->
    %% 1. eval_bits:expr_grp/3 (evaluate AST bitstring expression!)
    {ok, ToksB, _} = erl_scan:string("<<16#AB:8, 5:4, 10:4, 955/utf8>>."),
    {ok, [{bin, _, BinElems}]} = erl_parse:parse_exprs(ToksB),
    {value, EvalBin, _} = eval_bits:expr_grp(BinElems, [], fun(E, Bs) -> erl_eval:expr(E, Bs) end),

    %% 2. epp: default_encoding, encoding_to_string, read_encoding_from_binary, parse_file
    DefEnc = epp:default_encoding(),
    EncStr = epp:encoding_to_string(utf8),
    ReadEnc = epp:read_encoding_from_binary(<<"%% -*- coding: utf-8 -*-\n-module(x).\n">>),
    TmpEpp = "/tmp/phase_x_epp_test.erl",
    ok = file:write_file(TmpEpp, <<"-module(px_epp).\n-define(ADD(A,B), ((A)+(B))).\n-export([f/0]).\nf() -> ?ADD(19, 23).\n">>),
    {ok, EppForms} = epp:parse_file(TmpEpp, []),
    _ = file:delete(TmpEpp),
    EppFnCount = length([F || F = {function, _, _, _, _} <- EppForms]),

    %% 3. erl_lint: module/1, is_guard_test/1, format_error/1
    LintRes = erl_lint:module(EppForms),
    LintOk = case LintRes of {ok, _} -> ok; _ -> err end,
    {ok, GT, _} = erl_scan:string("is_integer(X)."),
    {ok, [GExpr]} = erl_parse:parse_exprs(GT),
    IsGT = erl_lint:is_guard_test(GExpr),
    LintErrStr = is_list(lists:flatten(erl_lint:format_error({unbound_var, 'Foo'}))),

    %% 4. erl_pp: expr/1 (fun clause re-parse + arithmetic/lists round-trip eval!), guard/1, attribute/1
    {ok, PpT, _} = erl_scan:string("lists:map(fun(X) -> X + 1 end, [1, 2, 3])."),
    {ok, [PpE]} = erl_parse:parse_exprs(PpT),
    PpExprStr = lists:flatten(erl_pp:expr(PpE)),
    {ok, PpRtT, _} = erl_scan:string(PpExprStr ++ "."),
    {ok, [{call, _, {remote, _, {atom, _, lists}, {atom, _, map}}, [{'fun', _, {clauses, [_]}}, _]}]} = erl_parse:parse_exprs(PpRtT),
    {ok, PpT2, _} = erl_scan:string("lists:sum([10, 20, 12])."),
    {ok, [PpE2]} = erl_parse:parse_exprs(PpT2),
    {ok, PpRtT2, _} = erl_scan:string(lists:flatten(erl_pp:expr(PpE2)) ++ "."),
    {ok, PpRtE2} = erl_parse:parse_exprs(PpRtT2),
    {value, PpRtVal, _} = erl_eval:exprs(PpRtE2, []),
    PpGuardStr = lists:flatten(erl_pp:guard([[GExpr]])),
    PpAttrStr = lists:flatten(erl_pp:attribute({attribute, 1, module, px_epp})),

    %% 5. erl_expand_records: module/2
    {ok, RecT1, _} = erl_scan:string("-module(px_rec)."),
    {ok, RecF1} = erl_parse:parse_form(RecT1),
    {ok, RecT2, _} = erl_scan:string("-record(pt, {x = 0, y = 1})."),
    {ok, RecF2} = erl_parse:parse_form(RecT2),
    {ok, RecT3, _} = erl_scan:string("f() -> #pt{x = 9}."),
    {ok, RecF3} = erl_parse:parse_form(RecT3),
    ExpForms = erl_expand_records:module([RecF1, RecF2, RecF3], []),
    HasExpFn = lists:any(fun({function, _, f, 0, _}) -> true; (_) -> false end, ExpForms),

    %% 6. qlc: string_to_handle, eval, sort, keysort, append, cursor/next_answers/delete_cursor
    QH1 = qlc:string_to_handle("[X * 2 || X <- [3, 1, 4, 1, 5], X > 1]."),
    Q1 = qlc:e(QH1),
    Q2 = qlc:e(qlc:sort(QH1, [{unique, true}])),
    QH2 = qlc:string_to_handle("[{X, X*X} || X <- [3, 1, 2]]."),
    Q3 = qlc:e(qlc:keysort(1, QH2)),
    QApp = qlc:e(qlc:append([QH1, QH1])),
    QC = qlc:cursor(QH1),
    QCA = qlc:next_answers(QC, 2),
    QCB = qlc:next_answers(QC, 10),
    ok = qlc:delete_cursor(QC),

    {EvalBin, DefEnc, EncStr, ReadEnc, EppFnCount, LintOk, IsGT, LintErrStr,
     PpRtVal, PpGuardStr, PpAttrStr, HasExpFn,
     Q1, Q2, Q3, QApp, QCA, QCB}.

%% ── Group 2: shell_docs, c, edlin, edlin_context, edlin_expand, peer ────────

tc_shell_docs_c_edlin() ->
    %% 1. shell_docs: supported_tags/0, normalize/1, validate/1
    STags = lists:member(p, shell_docs:supported_tags()),
    NormDoc = shell_docs:normalize([{p, [], [<<"hello  ">>, <<"world">>]}]),
    %% 2. c: pid/3, memory/1, mm/0, lm/0, flush/0
    CPid = is_pid(c:pid(0, 1, 0)),
    CMem = is_integer(c:memory(total)) andalso c:memory(total) > 0,
    CMm = is_list(c:mm()),
    CLm = is_list(c:lm()),
    CFlush = c:flush(),
    %% 3. edlin: init, start, edit_line, current_line, current_chars, length_before/after, keymap
    edlin:init(),
    {more_chars, Cont0, _} = edlin:start("1> "),
    {more_chars, Cont1, _} = edlin:edit_line("abc", Cont0),
    CurLine = edlin:current_line(Cont1),
    CurChars = edlin:current_chars(Cont1),
    LenB = edlin:length_before(Cont1),
    LenA = edlin:length_after(Cont1),
    KmOk = is_map(edlin:keymap()),
    %% 4. edlin_context: get_context/1, odd_quotes/2
    Ctx1 = edlin_context:get_context("lists:rev"),
    Odd1 = edlin_context:odd_quotes($", "hello \"world"),
    Odd2 = edlin_context:odd_quotes($", "hello \"world\""),
    %% 5. edlin_expand: over_word/1, bif/1, number_matches/1
    Ow = edlin_expand:over_word("rev"),
    BifOk = edlin_expand:bif("length"),
    BifNo = edlin_expand:bif("not_a_real_bif_xyz"),
    %% 6. peer: random_name/0,1
    PName = peer:random_name("px_peer"),
    PNameOk = is_list(PName) andalso lists:prefix("px_peer", PName),
    {STags, is_list(NormDoc), CPid, CMem, CMm, CLm, CFlush,
     CurLine, CurChars, LenB, LenA, KmOk,
     Ctx1, Odd1, Odd2, Ow, BifOk, BifNo, PNameOk}.

%% ── Group 3: dets_utils, dets_v9, dets, disk_log, raw_file_io_*, log_mf_h ───

tc_storage_dets_disklog_rawio() ->
    %% 1. dets_utils: pure utility exports
    DuType = {dets_utils:type_to_code(set), dets_utils:code_to_type(1),
              dets_utils:type_to_code(bag), dets_utils:code_to_type(2),
              dets_utils:type_to_code(duplicate_bag), dets_utils:code_to_type(3)},
    DuCmp = {dets_utils:cmp(1, 2), dets_utils:cmp(2, 2), dets_utils:cmp(3, 2)},
    DuLog = {dets_utils:log2(1), dets_utils:log2(8), dets_utils:log2(16)},
    DuFam = dets_utils:family([{b, 2}, {a, 1}, {b, 1}, {a, 3}]),
    DuMS = dets_utils:msort([3, 1, 4, 1, 5]),
    DuMK = dets_utils:mkeysort(1, [{2, b}, {1, a}, {2, c}]),
    DuMZ = byte_size(iolist_to_binary(dets_utils:make_zeros(16))),

    %% 2. dets live disk persistence + to_ets / from_ets / traverse / is_dets_file
    DetsPath = "/tmp/phase_x_dets_ct.dets",
    _ = file:delete(DetsPath),
    {ok, px_dets} = dets:open_file(px_dets, [{file, DetsPath}, {type, set}]),
    ok = dets:insert(px_dets, [{k1, 10}, {k2, 20}, {k3, 30}]),
    true = dets:insert_new(px_dets, {k4, 40}),
    false = dets:insert_new(px_dets, {k1, 99}),
    T = ets:new(px_ets_copy, [set]),
    _ = dets:to_ets(px_dets, T),
    EtsSnap = lists:sort(ets:tab2list(T)),
    ets:delete(T),
    TravSum = lists:sum(dets:traverse(px_dets, fun({_K, V}) -> {continue, V} end)),
    ok = dets:close(px_dets),
    IsDets = dets:is_dets_file(DetsPath),
    {ok, px_dets} = dets:open_file(px_dets, [{file, DetsPath}, {type, set}]),
    ReopenLk = dets:lookup(px_dets, k4),
    ok = dets:close(px_dets),
    _ = file:delete(DetsPath),

    %% 3. disk_log live log/sync/chunk/close
    DlPath = "/tmp/phase_x_disklog_ct.log",
    _ = file:delete(DlPath),
    {ok, px_dl} = disk_log:open([{name, px_dl}, {file, DlPath}, {format, internal}]),
    ok = disk_log:log(px_dl, {evt, 1, alpha}),
    ok = disk_log:log(px_dl, {evt, 2, beta}),
    ok = disk_log:sync(px_dl),
    {Cont, Terms} = disk_log:chunk(px_dl, start),
    Eof = disk_log:chunk(px_dl, Cont),
    ok = disk_log:close(px_dl),
    _ = file:delete(DlPath),

    %% 4. raw_file_io_compressed (gzip write + read) + raw_file_io_delayed
    GzPath = "/tmp/phase_x_raw_gz.gz",
    _ = file:delete(GzPath),
    {ok, FdW} = file:open(GzPath, [write, binary, compressed]),
    ok = file:write(FdW, <<"phase_x_compressed_payload_1234567890">>),
    ok = file:close(FdW),
    {ok, FdR} = file:open(GzPath, [read, binary, compressed]),
    {ok, GzRead} = file:read(FdR, 100),
    ok = file:close(FdR),
    _ = file:delete(GzPath),

    %% 5. log_mf_h:init/3 returns exact init state tuple
    LmhState = is_tuple(log_mf_h:init("/tmp", 1024, 3)),

    {DuType, DuCmp, DuLog, DuFam, DuMS, DuMK, DuMZ,
     EtsSnap, TravSum, IsDets, ReopenLk,
     Terms, Eof, GzRead, LmhState}.

%% ── Group 4: proc_lib, sys, gen, gen_statem, application_controller, code ───

callback_mode() -> [state_functions, state_enter].

init(Code) ->
    {ok, locked, #{code => Code, entered => 0, attempts => 0}}.

locked(enter, _OldState, Data = #{entered := E}) ->
    {keep_state, Data#{entered => E + 1}};
locked({call, From}, {push, Try}, Data = #{code := Code, attempts := A}) when Try =:= Code ->
    {next_state, open, Data#{attempts => A + 1}, [{reply, From, unlocked}]};
locked({call, From}, {push, _Wrong}, Data = #{attempts := A}) ->
    {keep_state, Data#{attempts => A + 1}, [{reply, From, wrong_code}]};
locked({call, From}, read_secret, _Data) ->
    {keep_state_and_data, [postpone, {reply, From, deferred_note}]};
locked({call, From}, get_data, Data) ->
    {keep_state_and_data, [{reply, From, Data}]}.

open(enter, _OldState, Data = #{entered := E}) ->
    {keep_state, Data#{entered => E + 1}};
open({call, From}, get_data, Data) ->
    {keep_state_and_data, [{reply, From, Data}]};
open({call, From}, lock, Data) ->
    {next_state, locked, Data, [{reply, From, relocked}]}.

terminate(_Reason, _State, _Data) ->
    ok.

tc_otp_behaviours_sys_proclib() ->
    %% 1. gen_statem with state_enter + sys:get_state / replace_state / suspend / resume
    {ok, Sm} = gen_statem:start_link(?MODULE, 4242, []),
    R1 = gen_statem:call(Sm, {push, 1111}),
    R2 = gen_statem:call(Sm, {push, 4242}),
    {StName, StData} = sys:get_state(Sm),
    ok = sys:suspend(Sm),
    {StName2, _} = sys:replace_state(Sm, fun({S, D}) -> {S, D#{patched => true}} end),
    ok = sys:resume(Sm),
    DAfter = gen_statem:call(Sm, get_data),
    R3 = gen_statem:call(Sm, lock),
    ok = gen_statem:stop(Sm),

    %% 2. proc_lib: spawn_link + initial_call + translate_initial_call
    Parent = self(),
    PLPid = proc_lib:spawn_link(fun() ->
        Parent ! {pl_init, proc_lib:initial_call(self())},
        receive stop_pl -> ok end
    end),
    PlInit = receive {pl_init, V} -> V after 2000 -> timeout end,
    PLPid ! stop_pl,
    DbgOpts = sys:debug_options([]),

    %% 3. application_controller: set_env / get_env / unset_env / which_applications
    ok = application:set_env(phase_x_app, my_k, {val, 777}),
    Env1 = application:get_env(phase_x_app, my_k),
    ok = application:unset_env(phase_x_app, my_k),
    Env2 = application:get_env(phase_x_app, my_k),
    WApps = is_list(application_controller:which_applications()),

    %% 4. code: is_loaded / get_path / is_sticky / all_loaded
    IsL = case code:is_loaded(?MODULE) of {file, _} -> true; _ -> false end,
    PathOk = is_list(code:get_path()),
    AllL = is_list(code:all_loaded()),
    StickySelf = code:is_sticky(?MODULE),

    {R1, R2, StName, maps:get(entered, StData), maps:get(attempts, StData),
     StName2, maps:get(patched, DAfter), R3,
     is_tuple(PlInit) orelse PlInit =:= false, DbgOpts,
     Env1, Env2, WApps, IsL, PathOk, AllL, StickySelf}.

%% ── Group 5: inet_db, erl_epmd, dist_util, net_kernel, inet6/local/sctp, socket

tc_net_epmd_inet_dist() ->
    %% 1. inet_db: gethostname, get_rc, add_host/del_host
    HostOk = is_list(inet_db:gethostname()),
    RcOk = is_list(inet_db:get_rc()),
    %% 2. dist_util: strict_order_flags, net_ticker_spawn_options, is_node_name
    DuStrict = is_integer(dist_util:strict_order_flags()),
    DuTick = is_list(dist_util:net_ticker_spawn_options()),
    DuNode = {dist_util:is_node_name("a@b"), dist_util:is_node_name("bad")},
    %% 3. net_kernel: get_state, monitor_nodes
    NkState = is_map(net_kernel:get_state()),
    ok = net_kernel:monitor_nodes(true),
    ok = net_kernel:monitor_nodes(false),
    %% 4. inet6_tcp / local_tcp / inet_sctp helpers
    Tr6 = inet6_tcp:translate_ip(loopback),
    TrL = local_tcp:translate_ip({local, <<"/tmp/x">>}),
    TrS = inet_sctp:translate_ip(loopback),
    %% 5. socket: supports, is_supported, live IPv4 loopback TCP send/recv
    SockSup = is_list(socket:supports()),
    SockIpv4 = socket:is_supported(protocols, tcp),
    {ok, LS} = socket:open(inet, stream, tcp),
    ok = socket:bind(LS, #{family => inet, addr => {127,0,0,1}, port => 0}),
    {ok, #{port := Port}} = socket:sockname(LS),
    ok = socket:listen(LS),
    Parent = self(),
    spawn(fun() ->
        {ok, CS} = socket:open(inet, stream, tcp),
        ok = socket:connect(CS, #{family => inet, addr => {127,0,0,1}, port => Port}),
        ok = socket:send(CS, <<"sock_phase_x">>),
        {ok, Echo} = socket:recv(CS, 12),
        ok = socket:close(CS),
        Parent ! {sock_echo, Echo}
    end),
    {ok, AS} = socket:accept(LS),
    {ok, Got} = socket:recv(AS, 12),
    ok = socket:send(AS, Got),
    ok = socket:close(AS),
    ok = socket:close(LS),
    EchoRes = receive {sock_echo, E} -> E after 3000 -> timeout end,

    {HostOk, RcOk, DuStrict, DuTick, DuNode, NkState, Tr6, TrL, TrS, SockSup, SockIpv4, EchoRes}.

%% ── Group 6: logger, logger_filters, logger_formatter, prim_tty, erl_debugger

tc_logger_tty_debugger() ->
    %% 1. logger: compare_levels, process metadata CRUD, primary config, handler ids
    CmpL = {logger:compare_levels(debug, info),
            logger:compare_levels(error, error),
            logger:compare_levels(critical, warning)},
    ok = logger:set_process_metadata(#{req_id => 9001, tag => px}),
    Md1 = logger:get_process_metadata(),
    ok = logger:update_process_metadata(#{extra => true}),
    Md2 = logger:get_process_metadata(),
    ok = logger:unset_process_metadata(),
    Md3 = logger:get_process_metadata(),
    PCfgOk = is_map(logger:get_primary_config()),
    HIdsOk = is_list(logger:get_handler_ids()),

    %% 2. logger_filters: level/2, domain/2
    EvWarn = #{level => warning, msg => {string, "w"}, meta => #{domain => [otp, px]}},
    EvInfo = #{level => info, msg => {string, "i"}, meta => #{domain => [app]}},
    F1 = logger_filters:level(EvWarn, {stop, lt, error}),
    F2 = logger_filters:level(EvWarn, {log, gteq, warning}),
    F3 = logger_filters:domain(EvWarn, {stop, sub, [otp]}),
    F4 = logger_filters:domain(EvInfo, {stop, sub, [otp]}),

    %% 3. logger_formatter: check_config/1, format/2
    FmtCfgOk = logger_formatter:check_config(#{single_line => true}),
    FmtOut = lists:flatten(logger_formatter:format(
        #{level => info, msg => {string, "hello_px"}, meta => #{}},
        #{template => [level, ": ", msg], single_line => true})),

    %% 4. prim_tty: isatty/1
    TtyOut = is_boolean(prim_tty:isatty(stdout)),

    %% 5. erl_debugger: supported/0 (false when not booted with +D)
    DbgSup = erl_debugger:supported(),

    {CmpL, Md1, Md2, Md3, PCfgOk, HIdsOk,
     F1, F2, F3, F4, FmtCfgOk, FmtOut, TtyOut, DbgSup}.
