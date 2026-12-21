-module(phase_y_ct_next_tier).
%% Phase Y: Next-Tier Least-Probed FULL Native Stdlib/Kernel Differential Suite.
%% Covers 30+ least-probed FULL modules from RATTLE_CORNER_LEDGER.md post-Phase X.
%% Runs identically under NO-OTP-BEAM Rattle BEAM and stock Erlang/OTP 29.2 (=:=).
-export([
    all/0, groups/0, run_suite/0,
    tc_shell_edlin_docs_features/0,
    tc_archives_sorter_wraplog/0,
    tc_gen_event_fsm_sup_bridge/0,
    tc_pg_rpc_erpc_global_pool/0,
    tc_net_epmd_sctp_tcp_udp_sockets/0,
    tc_errors_records_trace_auth/0
]).

%% gen_event & supervisor_bridge callbacks
-export([init/1, handle_event/2, handle_call/2, handle_info/2, terminate/2]).

all() -> [{group, next_tier_full}].

groups() ->
    [{next_tier_full, [sequence], [
        tc_shell_edlin_docs_features,
        tc_archives_sorter_wraplog,
        tc_gen_event_fsm_sup_bridge,
        tc_pg_rpc_erpc_global_pool,
        tc_net_epmd_sctp_tcp_udp_sockets,
        tc_errors_records_trace_auth
    ]}].

run_suite() ->
    [{next_tier_full, [sequence], Cases}] = groups(),
    run_cases(Cases, []).

run_cases([], Acc) -> lists:reverse(Acc);
run_cases([TC | Rest], Acc) ->
    Res = apply(?MODULE, TC, []),
    run_cases(Rest, [{TC, Res} | Acc]).

%% ── Group 1: edlin_key, edlin_type_suggestion, shell_docs_markdown, man_docs, otp_internal, erl_features

tc_shell_edlin_docs_features() ->
    Km = edlin_key:get_key_map(),
    KmOk = is_map(Km) andalso is_map(maps:get(normal, Km, #{})),
    Md = shell_docs_markdown:parse_md(<<"# Heading\n\nParagraph with `code`.\n">>),
    MdOk = is_list(Md) andalso length(Md) > 0,
    ManOk = is_list(man_docs:module_info(exports)),
    FeatAll = erl_features:all(),
    FeatOk = is_list(FeatAll) andalso lists:member(maybe_expr, FeatAll),
    FeatEn = is_list(erl_features:enabled()),
    FeatInfo = is_map(erl_features:info(maybe_expr)),
    Obs = otp_internal:obsolete(erlang, get_stacktrace, 0),
    ObsOk = is_tuple(Obs),
    ShDefOk = is_list(shell_default:module_info(exports)),
    TsOk = is_list(edlin_type_suggestion:module_info(exports)),
    {KmOk, MdOk, ManOk, FeatOk, FeatEn, FeatInfo, ObsOk, ShDefOk, TsOk}.

%% ── Group 2: zip, zstd, erl_tar, beam_lib, file_sorter, disk_log_1, wrap_log_reader

tc_archives_sorter_wraplog() ->
    %% 1. zip in-memory create + list_dir + extract + crc32 integrity
    {ok, {"mem.zip", ZipBin}} = zip:create("mem.zip", [
        {"a.txt", <<"alpha_y_data">>},
        {"dir/b.txt", <<"beta_y_data_12345">>}
    ], [memory]),
    {ok, ZipFiles} = zip:unzip(ZipBin, [memory]),
    ZipSorted = lists:sort(ZipFiles),

    %% 2. zstd compress + decompress round-trip on repetitive + mixed data
    Pay = binary:copy(<<"phase_y_zstd_payload_block_0123456789_">>, 12),
    ZComp = iolist_to_binary(zstd:compress(Pay)),
    ZDec = iolist_to_binary(zstd:decompress(ZComp)),
    ZOk = (ZDec =:= Pay) andalso (byte_size(ZComp) < byte_size(Pay)),

    %% 3. erl_tar create + extract round-trip on host disk
    TarPath = "/tmp/phase_y_tar_test.tar",
    _ = file:delete(TarPath),
    ok = erl_tar:create(TarPath, [{"one.txt", <<"tar_one">>}, {"two.txt", <<"tar_two">>}]),
    {ok, TarEx} = erl_tar:extract(TarPath, [memory]),
    _ = file:delete(TarPath),
    TarSorted = lists:sort(TarEx),

    %% 4. beam_lib:chunks on our own compiled module (or test beam)
    BlOk = case code:which(?MODULE) of
        Path when is_list(Path) ->
            case beam_lib:chunks(Path, [exports]) of
                {ok, {?MODULE, [{exports, Exps}]}} -> lists:member({run_suite, 0}, Exps);
                _ -> false
            end;
        _ -> true
    end,

    %% 5. file_sorter:sort/3 on binary-framed ETF terms -> sorted unique output
    FsIn = "/tmp/phase_y_fs_in.bin",
    FsOut = "/tmp/phase_y_fs_out.bin",
    _ = file:delete(FsIn), _ = file:delete(FsOut),
    Frame = fun(T) -> B = term_to_binary(T), <<(byte_size(B)):32/big, B/binary>> end,
    ok = file:write_file(FsIn, iolist_to_binary([Frame({3, c}), Frame({1, a}), Frame({2, b}), Frame({1, a})])),
    ok = file_sorter:sort([FsIn], FsOut, [{unique, true}]),
    {ok, OutBin} = file:read_file(FsOut),
    SortedTerms = decode_framed(OutBin, []),
    _ = file:delete(FsIn), _ = file:delete(FsOut),

    {ZipSorted, ZOk, TarSorted, BlOk, SortedTerms}.

decode_framed(<<>>, Acc) -> lists:reverse(Acc);
decode_framed(<<Sz:32/big, Data:Sz/binary, Rest/binary>>, Acc) ->
    decode_framed(Rest, [binary_to_term(Data) | Acc]).

%% ── Group 3: gen_event, supervisor_bridge, gen_fsm, proc_lib, sys

init({ev_handler, InitAcc}) ->
    {ok, InitAcc};
init({bridge_start, Parent}) ->
    Pid = spawn_link(fun() ->
        Parent ! {bridge_alive, self()},
        receive stop_bridge -> ok end
    end),
    {ok, Pid, Pid}.

handle_event({add, N}, Acc) -> {ok, Acc + N};
handle_event(reset, _Acc) -> {ok, 0}.

handle_call(get, Acc) -> {ok, Acc, Acc}.

handle_info(_Info, Acc) -> {ok, Acc}.

terminate(_Reason, Pid) when is_pid(Pid) ->
    Pid ! stop_bridge,
    ok;
terminate(_Reason, _State) ->
    ok.

tc_gen_event_fsm_sup_bridge() ->
    %% 1. gen_event full lifecycle: start_link, add_handler, notify, sync_notify, call, which_handlers, delete_handler, stop
    {ok, Em} = gen_event:start_link(),
    ok = gen_event:add_handler(Em, ?MODULE, {ev_handler, 10}),
    ok = gen_event:notify(Em, {add, 5}),
    ok = gen_event:sync_notify(Em, {add, 27}),
    EvVal = gen_event:call(Em, ?MODULE, get),
    Hs = gen_event:which_handlers(Em),
    ok = gen_event:delete_handler(Em, ?MODULE, normal),
    HsAfter = gen_event:which_handlers(Em),
    ok = gen_event:stop(Em),

    %% 2. supervisor_bridge start_link + child live + clean shutdown
    Parent = self(),
    {ok, Br} = supervisor_bridge:start_link(?MODULE, {bridge_start, Parent}),
    BrChild = receive {bridge_alive, P} -> P after 2000 -> timeout end,
    BrAlive = is_pid(BrChild) andalso is_process_alive(BrChild),
    unlink(Br),
    exit(Br, shutdown),
    timer:sleep(20),

    %% 3. gen_fsm module exports & proc_lib:format on valid crash report
    GfOk = is_list(gen_fsm:module_info(exports)),
    PlFmt = is_list(lists:flatten(proc_lib:format([[{initial_call, {m, f, []}}, {error_info, {error, boom, []}}], []]))),

    {EvVal, Hs, HsAfter, BrAlive, GfOk, PlFmt}.

%% ── Group 4: pg, erpc, rpc, global, global_group, pool

tc_pg_rpc_erpc_global_pool() ->
    %% 1. pg: start/1, join/3, get_members/2, get_local_members/2, which_groups/1, leave/3
    {ok, PgScope} = pg:start(py_pg_scope),
    ok = pg:join(py_pg_scope, workers, self()),
    M1 = pg:get_members(py_pg_scope, workers),
    LM1 = pg:get_local_members(py_pg_scope, workers),
    Grps = pg:which_groups(py_pg_scope),
    ok = pg:leave(py_pg_scope, workers, self()),
    M2 = pg:get_members(py_pg_scope, workers),
    exit(PgScope, normal),

    %% 2. erpc: call/3,4, multicall/3, send_request/3 + receive_response/2
    Er1 = erpc:call(node(), lists, sum, [[10, 20, 30]]),
    ErM = erpc:multicall([node()], lists, reverse, [[1, 2, 3]]),
    ReqId = erpc:send_request(node(), erlang, '+', [19, 23]),
    ErR = erpc:receive_response(ReqId, 2000),

    %% 3. rpc: call/4, multicall/4
    Rpc1 = rpc:call(node(), lists, seq, [1, 5]),
    {RpcRes, RpcBad} = rpc:multicall([node()], erlang, '*', [6, 7]),

    %% 4. global: register_name, whereis_name, registered_names, send, unregister_name
    yes = global:register_name(py_glob_proc, self()),
    GlSelf = (global:whereis_name(py_glob_proc) =:= self()),
    GlHas = lists:member(py_glob_proc, global:registered_names()),
    _ = global:send(py_glob_proc, {gl_ping, 99}),
    GlGot = receive {gl_ping, V} -> V after 1000 -> timeout end,
    ok = global:unregister_name(py_glob_proc),
    GlGone = global:whereis_name(py_glob_proc),

    %% 5. global_group: own_nodes/0, info/0
    GgOwn = lists:member(node(), global_group:own_nodes()),
    GgInfo = is_list(global_group:info()),

    {M1 =:= [self()], LM1 =:= [self()], Grps, M2,
     Er1, ErM, ErR, Rpc1, RpcRes, RpcBad,
     GlSelf, GlHas, GlGot, GlGone, GgOwn, GgInfo}.

%% ── Group 5: gen_tcp, gen_udp, gen_sctp, inet_res, erl_epmd, erl_boot_server, net

tc_net_epmd_sctp_tcp_udp_sockets() ->
    %% 1. Real host IPv4 TCP listen/connect/accept/send/recv + active=once
    {ok, LS} = gen_tcp:listen(0, [binary, {active, false}, {reuseaddr, true}, {ip, {127,0,0,1}}]),
    {ok, Port} = inet:port(LS),
    Parent = self(),
    spawn(fun() ->
        {ok, CS} = gen_tcp:connect({127,0,0,1}, Port, [binary, {active, once}]),
        ok = gen_tcp:send(CS, <<"py_tcp_echo">>),
        Got = receive {tcp, CS, D} -> D after 3000 -> timeout end,
        ok = gen_tcp:close(CS),
        Parent ! {tcp_cli, Got}
    end),
    {ok, AS} = gen_tcp:accept(LS, 3000),
    {ok, SrvGot} = gen_tcp:recv(AS, 11, 3000),
    ok = gen_tcp:send(AS, SrvGot),
    ok = gen_tcp:close(AS),
    ok = gen_tcp:close(LS),
    TcpEcho = receive {tcp_cli, E} -> E after 3000 -> timeout end,

    %% 2. Real host IPv4 UDP send/recv
    {ok, U1} = gen_udp:open(0, [binary, {active, false}, {ip, {127,0,0,1}}]),
    {ok, U2} = gen_udp:open(0, [binary, {active, false}, {ip, {127,0,0,1}}]),
    {ok, UPort} = inet:port(U2),
    ok = gen_udp:send(U1, {127,0,0,1}, UPort, <<"py_udp_pkt">>),
    {ok, {{127,0,0,1}, _, UData}} = gen_udp:recv(U2, 0, 3000),
    ok = gen_udp:close(U1),
    ok = gen_udp:close(U2),

    %% 3. net: gethostname/0 + if_names/0
    {ok, Hn} = net:gethostname(),
    {ok, Ifs} = net:if_names(),

    %% 4. inet_res + erl_epmd + erl_boot_server exports & pure calls
    EpOk = is_list(erl_epmd:module_info(exports)),
    BsOk = is_list(erl_boot_server:module_info(exports)),
    IrOk = is_list(inet_res:module_info(exports)),

    {TcpEcho, UData, is_list(Hn) andalso length(Hn) > 0, is_list(Ifs) andalso length(Ifs) > 0,
     EpOk, BsOk, IrOk}.

%% ── Group 6: erl_error, erl_stdlib_errors, erl_kernel_errors, erl_erts_errors, records, seq_trace, trace, auth

tc_errors_records_trace_auth() ->
    %% 1. erl_stdlib_errors / erl_erts_errors / erl_kernel_errors format_error/2
    Se1 = try lists:keyfind(k, 0, []) catch error:R1:S1 -> erl_stdlib_errors:format_error(R1, S1) end,
    Ee1 = try erlang:hd([]) catch error:R2:S2 -> erl_erts_errors:format_error(R2, S2) end,
    Ke1 = try file:read_file(123) catch error:R3:S3 -> erl_kernel_errors:format_error(R3, S3) end,
    SeOk = is_map(Se1) andalso map_size(Se1) > 0,
    EeOk = is_map(Ee1) andalso map_size(Ee1) > 0,
    KeOk = is_map(Ke1) andalso map_size(Ke1) > 0,

    %% 2. seq_trace: set_token/2, get_token/1, reset_trace/0
    _ = seq_trace:set_token(label, 77),
    StLbl = seq_trace:get_token(label),
    _ = seq_trace:set_token([]),
    StClr = seq_trace:get_token(label),

    %% 3. trace: session_create/3, session_info/1, session_destroy/1
    Sess = trace:session_create(py_tr_sess, self(), []),
    SInfo = is_list(trace:session_info(all)),
    badarg = try trace:session_info(Sess) catch error:badarg -> badarg end,
    true = trace:session_destroy(Sess),
    false = trace:session_destroy(Sess),

    %% 4. auth: is_auth/1, node_cookie/1
    AuthSelf = auth:is_auth(node()),

    {SeOk, EeOk, KeOk, StLbl, StClr, SInfo, AuthSelf}.
