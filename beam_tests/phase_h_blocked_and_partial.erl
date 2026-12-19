-module(phase_h_blocked_and_partial).
-behaviour(application).
-compile(nowarn_deprecated_function).
-compile(nowarn_removed).

-export([
    %% Application callbacks for full application_controller/master/starter test
    start/2, start_phase/3, stop/1,
    %% Attacking previously BLOCKED modules (genuine pure-Rattle / OTP)
    h_inet_dns_tsig/0,
    h_man_docs/0,
    h_edlin_type_suggestion/0,
    h_application_full_lifecycle/0,
    h_global_search/0,
    h_group_history/0,
    h_shell_pure/0,
    %% Deepening PARTIAL modules toward full coverage
    h_dets_full_persistence/0,
    h_os_deep/0,
    h_prim_tty_sighandler_deep/0,
    h_erts_debug_deep/0,
    h_io_protocol/0,
    h_error_logger_deep/0,
    h_global_deep/0,
    h_erpc_deep/0,
    h_rpc_deep/0,
    h_zstd_deep/0,
    h_file_and_server_deep/0,
    h_net_and_sockets_deep/0,
    all_probes/0
]).

all_probes() ->
    [
        h_inet_dns_tsig, h_man_docs, h_edlin_type_suggestion,
        h_application_full_lifecycle, h_global_search, h_group_history,
        h_shell_pure, h_dets_full_persistence, h_os_deep,
        h_prim_tty_sighandler_deep, h_erts_debug_deep, h_io_protocol,
        h_error_logger_deep, h_global_deep, h_erpc_deep, h_rpc_deep,
        h_zstd_deep, h_file_and_server_deep, h_net_and_sockets_deep
    ].

%% ── Application behaviour callbacks ──────────────────────────────────────────
start(_Type, _Args) ->
    Pid = spawn_link(fun() -> receive stop -> ok end end),
    {ok, Pid}.

start_phase(boot_phase, _Type, _Args) ->
    application:set_env(h_demo_app, phase_ran, yes_boot_phase),
    ok.

stop(_State) ->
    ok.

%% ── 1. `inet_dns_tsig` (pure-Rattle SHA-1, SHA-256, MD5, RFC 2104 HMAC!) ─────
h_inet_dns_tsig() ->
    Msg = inet_dns:encode(inet_dns:make_msg([
        {header, inet_dns:make_header([{id, 42}])},
        {qdlist, [inet_dns:make_dns_query([{domain, "example.com"}, {type, a}, {class, in}])]}
    ])),
    %% Test SHA-256, SHA-1, and MD5 TSIG signing + verification roundtrips!
    Res = lists:map(fun(Alg) ->
        S0 = inet_dns_tsig:init([{key, {"test.key", <<"secretkey1234567">>}}, {alg, Alg}]),
        {ok, Signed, _S1} = inet_dns_tsig:sign(Msg, S0),
        {ok, Dec} = inet_dns:decode(Signed),
        Sv = inet_dns_tsig:init([{keys, [{"test.key", <<"secretkey1234567">>}]}, {alg, Alg}]),
        {VTag, _} = inet_dns_tsig:verify(Signed, Dec, Sv),
        %% Also verify tampering is rejected!
        BadKey = inet_dns_tsig:init([{keys, [{"test.key", <<"wrong-secret-key">>}]}, {alg, Alg}]),
        {ErrTag, _} = inet_dns_tsig:verify(Signed, Dec, BadKey),
        {Alg, VTag, ErrTag}
    end, [sha256, sha, md5]),
    Res.

%% ── 2. `man_docs` (EEP-48 docs_v1 -> roff manpage generation!) ───────────────
h_man_docs() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    Docs = {docs_v1, 1, erlang, <<"text/markdown">>,
            #{<<"en">> => <<"Demo module for OTP Rattle.">>},
            #{},
            [{{function, foo, 1}, 1, [<<"foo(X)">>],
              #{<<"en">> => <<"Returns X unchanged.">>}, #{}}]},
    Roff = iolist_to_binary(man_docs:module_to_manpage(demo_m, "/lib/kernel/doc/demo_m.md", Docs, "3")),
    {byte_size(Roff) > 50, binary:match(Roff, <<"foo(X)">>) =/= nomatch}.

%% ── 3. `edlin_type_suggestion` ───────────────────────────────────────────────
h_edlin_type_suggestion() ->
    T1 = edlin_type_suggestion:get_atoms([], [{atom, alpha}, {atom, beta}], []),
    T2 = edlin_type_suggestion:get_arity([], {type, 0, integer, []}, []),
    P1 = edlin_type_suggestion:print_type(foo, {type, 0, integer, []}, []),
    {T1, T2, is_list(P1) andalso length(P1) > 0}.

%% ── 4. Full OTP Application Lifecycle (`application`, `application_controller`, `application_master`, `application_starter`)
h_application_full_lifecycle() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    AppSpec = {application, h_demo_app,
               [{description, "Phase H Demo OTP App"},
                {vsn, "1.0.0"},
                {modules, [phase_h_blocked_and_partial]},
                {registered, []},
                {applications, []},
                {mod, {phase_h_blocked_and_partial, []}},
                {start_phases, [{boot_phase, []}]},
                {env, [{greeting, <<"hello_otp">>}]}]},
    ok = application:load(AppSpec),
    ok = application:start(h_demo_app),
    {ok, yes_boot_phase} = application:get_env(h_demo_app, phase_ran),
    {ok, <<"hello_otp">>} = application:get_env(h_demo_app, greeting),
    ok = application:set_env(h_demo_app, greeting, <<"updated">>),
    {ok, <<"updated">>} = application:get_env(h_demo_app, greeting),
    ok = application:unset_env(h_demo_app, greeting),
    undefined = application:get_env(h_demo_app, greeting),
    {ok, "1.0.0"} = application:get_key(h_demo_app, vsn),
    Running = lists:keymember(h_demo_app, 1, application:which_applications()),
    ok = application:stop(h_demo_app),
    ok = application:unload(h_demo_app),
    AfterStop = lists:keymember(h_demo_app, 1, application:which_applications()),
    {Running, AfterStop}.

%% ── 5. `global_search` ───────────────────────────────────────────────────────
h_global_search() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    case whereis(global_name_server) of
        undefined -> {ok, _} = global:start_link();
        _ -> ok
    end,
    case whereis(global_group) of
        undefined -> {ok, _} = global_group:start_link();
        _ -> ok
    end,
    Ref1 = make_ref(),
    P1 = global_search:start(names, {group, [], {self(), Ref1}}),
    R1 = receive {Ref1, Names} -> Names after 200 -> timeout end,
    P1 ! kill,
    Ref2 = make_ref(),
    P2 = global_search:start(whereis, {node, node(), h_gs_missing, {self(), Ref2}}),
    R2 = receive {Ref2, Found} -> Found after 200 -> timeout end,
    P2 ! kill,
    {R1, R2}.

%% ── 6. `group_history` ───────────────────────────────────────────────────────
h_group_history() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    TmpSup = case whereis(kernel_safe_sup) of
        undefined ->
            P = spawn(fun() -> receive stop -> ok end end),
            register(kernel_safe_sup, P),
            P;
        _ -> undefined
    end,
    H = group_history:load(),
    case TmpSup of
        undefined -> ok;
        Pid -> unregister(kernel_safe_sup), Pid ! stop
    end,
    is_list(H).

%% ── 7. `shell` (pure Erlang configuration & restriction helpers) ─────────────
h_shell_pure() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    R1 = shell:local_allowed(v, [], []),
    R2 = shell:non_local_allowed({lists, reverse}, [], []),
    OldS = shell:strings(false),
    true = is_boolean(OldS),
    _ = shell:strings(OldS),
    OldC = shell:catch_exception(true),
    true = is_boolean(OldC),
    _ = shell:catch_exception(OldC),
    {R1, R2, true}.

%% ── 8. Deepened `dets` + `dets_v9` (full persistence, reopen, delete, foldl, match, select!)
h_dets_full_persistence() ->
    case whereis(dets_sup) of
        undefined -> {ok, _} = dets_sup:start_link();
        _ -> ok
    end,
    case whereis(dets) of
        undefined -> {ok, _} = dets_server:start_link();
        _ -> ok
    end,
    Path = "/tmp/otp_rattle_h_dets.dets",
    _ = file:delete(Path),
    {ok, T1} = dets:open_file(h_dets_tab, [{file, Path}, {type, set}]),
    ok = dets:insert(T1, [{a, 10}, {b, 20}, {c, 30}]),
    true = dets:insert_new(T1, {d, 40}),
    false = dets:insert_new(T1, {a, 999}),
    ok = dets:close(T1),
    %% Reopen same table name from disk and verify persistence + delete + foldl + match + select!
    {ok, T2} = dets:open_file(h_dets_tab, [{file, Path}]),
    L1 = dets:lookup(T2, a),
    L2 = dets:lookup(T2, d),
    ok = dets:delete(T2, b),
    L3 = dets:lookup(T2, b),
    Folded = lists:sort(dets:foldl(fun(X, Acc) -> [X | Acc] end, [], T2)),
    Matched = lists:sort(dets:match(T2, {'$1', '$2'})),
    Selected = lists:sort(dets:select(T2, [{{'$1', '$2'}, [{'>', '$2', 15}], ['$1']}])),
    ok = dets:close(T2),
    ok = file:delete(Path),
    {L1, L2, L3, Folded, Matched, Selected}.

%% ── 9. Deepened `os` (`putenv`/`getenv`/`unsetenv`/`perf_counter`/`set_signal`/`type`/`version`)
h_os_deep() ->
    true = os:putenv("OTP_RATTLE_H_VAR", "val42"),
    V1 = os:getenv("OTP_RATTLE_H_VAR"),
    V2 = os:getenv("OTP_RATTLE_H_VAR", "def"),
    true = os:unsetenv("OTP_RATTLE_H_VAR"),
    V3 = os:getenv("OTP_RATTLE_H_VAR"),
    V4 = os:getenv("OTP_RATTLE_H_VAR", "def"),
    P1 = os:perf_counter(),
    P2 = os:perf_counter(millisecond),
    ok = os:set_signal(sigwinch, handle),
    {unix, linux} = os:type(),
    {V1, V2, V3, V4, is_integer(P1), is_integer(P2), is_list(os:getenv())}.

%% ── 10. Deepened `prim_tty_sighandler` (`init/1` + `handle_event/2`) ─────────
h_prim_tty_sighandler_deep() ->
    {ok, St} = prim_tty_sighandler:init(#{parent => self(), reader => self()}),
    {ok, St} = prim_tty_sighandler:handle_event(other, St),
    ok.

%% ── 11. Deepened `erts_debug` (`same`, `flat_size`, `size`, `size_shared`, `copy_shared`)
h_erts_debug_deep() ->
    Term = {alpha, [1, 2, 3], #{k => <<"v">>}},
    S1 = erts_debug:same(Term, Term),
    S2 = erts_debug:same(a, b),
    FS = erts_debug:flat_size(Term),
    SZ = erts_debug:size(Term),
    CS = erts_debug:copy_shared(Term),
    {S1, S2, is_integer(FS) andalso FS > 0, is_integer(SZ) andalso SZ > 0, CS =:= Term}.

%% ── 12. Deepened `io` (full in-VM `io_request` group_leader protocol!) ───────
io_mock_loop(OutAcc, Lines) ->
    receive
        {io_request, From, ReplyAs, {put_chars, _Enc, Chars}} ->
            Bin = unicode:characters_to_binary(Chars),
            From ! {io_reply, ReplyAs, ok},
            io_mock_loop(<<OutAcc/binary, Bin/binary>>, Lines);
        {io_request, From, ReplyAs, {put_chars, _Enc, M, F, A}} ->
            Bin = unicode:characters_to_binary(apply(M, F, A)),
            From ! {io_reply, ReplyAs, ok},
            io_mock_loop(<<OutAcc/binary, Bin/binary>>, Lines);
        {io_request, From, ReplyAs, {get_line, _Enc, _Prompt}} ->
            case Lines of
                [L | Rest] ->
                    From ! {io_reply, ReplyAs, L},
                    io_mock_loop(OutAcc, Rest);
                [] ->
                    From ! {io_reply, ReplyAs, eof},
                    io_mock_loop(OutAcc, [])
            end;
        {get_output, Caller} ->
            Caller ! {io_out, OutAcc}
    end.

h_io_protocol() ->
    Srv = spawn(fun() -> io_mock_loop(<<>>, ["first\n", "second\n"]) end),
    ok = io:put_chars(Srv, "hello "),
    ok = io:format(Srv, "~s=~p", ["n", 42]),
    ok = io:nl(Srv),
    L1 = io:get_line(Srv, "> "),
    L2 = io:get_line(Srv, "> "),
    L3 = io:get_line(Srv, "> "),
    Srv ! {get_output, self()},
    Out = receive {io_out, B} -> B after 200 -> timeout end,
    {Out, L1, L2, L3, io:printable_range()}.

%% ── 13. Deepened `error_logger` ──────────────────────────────────────────────
h_error_logger_deep() ->
    W = error_logger:warning_map(),
    D = error_logger:get_format_depth(),
    L = error_logger:limit_term({a, [1, 2, 3]}),
    {lists:member(W, [warning, error, info]), D =:= unlimited orelse is_integer(D), L =:= {a, [1, 2, 3]}}.

%% ── 14. Deepened `global` (`register_name`, `re_register_name`, `send`, `set_lock`, `del_lock`, `trans`)
h_global_deep() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    case whereis(global_name_server) of
        undefined -> {ok, _} = global:start_link();
        _ -> ok
    end,
    Self = self(),
    yes = global:register_name(h_g1, Self),
    no = global:register_name(h_g1, Self),
    Self = global:whereis_name(h_g1),
    true = lists:member(h_g1, global:registered_names()),
    Self = global:send(h_g1, {g_hello, 99}),
    Got = receive {g_hello, 99} -> ok after 100 -> timeout end,
    yes = global:re_register_name(h_g1, Self),
    true = global:set_lock({h_lock, Self}, [node()], 1),
    true = global:del_lock({h_lock, Self}, [node()]),
    TransRes = global:trans({h_tlock, Self}, fun() -> trans_ok end, [node()], 1),
    global:unregister_name(h_g1),
    undefined = global:whereis_name(h_g1),
    {Got, TransRes}.

%% ── 15. Deepened `erpc` (`call`, `cast`, `multicall`, `send_request`/`receive_response`/`wait_response`)
h_erpc_deep() ->
    N = node(),
    R1 = erpc:call(N, lists, reverse, [[1, 2, 3]]),
    R2 = erpc:multicall([N], math, pow, [2, 8]),
    Req1 = erpc:send_request(N, lists, sum, [[10, 20, 30]]),
    R3 = erpc:receive_response(Req1),
    Req2 = erpc:send_request(N, erlang, length, [[a, b, c, d]]),
    {response, R4} = erpc:wait_response(Req2, 100),
    Self = self(),
    ok = erpc:cast(N, erlang, send, [Self, erpc_cast_ok]),
    R5 = receive erpc_cast_ok -> ok after 100 -> timeout end,
    {R1, R2, R3, R4, R5}.

%% ── 16. Deepened `rpc` (`call`, `cast`, `async_call`/`yield`, `pinfo`, `pmap`, `parallel_eval`)
h_rpc_deep() ->
    N = node(),
    R1 = rpc:call(N, lists, sort, [[3, 1, 2]]),
    Key = rpc:async_call(N, lists, sum, [[5, 6, 7]]),
    R2 = rpc:yield(Key),
    PI = rpc:pinfo(self(), status),
    PM = rpc:pmap({erlang, abs}, [], [-1, 2, -3]),
    PE = rpc:parallel_eval([{lists, sum, [[1, 2]]}, {erlang, length, [[a, b, c]]}]),
    {R1, R2, is_tuple(PI), PM, PE}.

%% ── 17. Deepened `zstd` (empty, 1-byte, short, RLE, real libzstd compressed, multi-frame, streaming)
h_zstd_deep() ->
    Payloads = [<<>>, <<"x">>, <<"hello zstd">>, binary:copy(<<"Z">>, 128),
                <<"0123456789abcdef0123456789abcdef">>],
    AllRt = lists:all(fun(P) ->
        iolist_to_binary(zstd:decompress(zstd:compress(P))) =:= P
    end, Payloads),
    %% Concatenated multi-frame decode
    C1 = iolist_to_binary(zstd:compress(<<"frame1+">>)),
    C2 = iolist_to_binary(zstd:compress(<<"frame2">>)),
    Multi = iolist_to_binary(zstd:decompress(<<C1/binary, C2/binary>>)),
    %% Real OTP 29.2 libzstd Compressed_Block frame
    RealFrame = <<40,181,47,253,32,23,149,0,0,96,104,101,108,108,111,32,
                  119,111,114,108,100,32,1,0,55,74,18>>,
    RealDec = iolist_to_binary(zstd:decompress(RealFrame)),
    {ok, DC} = zstd:context(decompress),
    {continue, _} = zstd:stream(DC, binary:part(RealFrame, 0, 10)),
    {done, StreamDec} = zstd:finish(DC, binary:part(RealFrame, 10, byte_size(RealFrame) - 10)),
    ok = zstd:close(DC),
    {AllRt, Multi, RealDec, iolist_to_binary(StreamDec) =:= RealDec}.

%% ── 18. Deepened `file`, `file_server`, `ram_file` ───────────────────────────
h_file_and_server_deep() ->
    P1 = "/tmp/otp_rattle_h_f1.txt",
    P2 = "/tmp/otp_rattle_h_f2.txt",
    ok = file:write_file(P1, <<"alpha-beta-gamma">>),
    ok = file:rename(P1, P2),
    {error, enoent} = file:read_file(P1),
    {ok, <<"alpha-beta-gamma">>} = file:read_file(P2),
    {ok, AllEntries} = file:list_dir_all("/tmp"),
    HasP2 = lists:member("otp_rattle_h_f2.txt", AllEntries),
    ok = file:delete(P2),
    %% ram_file copy + ipread_s32bu_p32bu
    {ok, R1} = ram_file:open(<<0,0,0,4, 0,0,0,8, "DATA">>, [binary, read]),
    {ok, {4, 8, <<"DATA">>}} = ram_file:ipread_s32bu_p32bu(R1, 0, 100),
    {ok, R2} = ram_file:open(<<>>, [binary, read, write]),
    {ok, 12} = ram_file:copy(R1, R2, 100),
    {ok, 12} = ram_file:get_size(R2),
    ok = ram_file:close(R1),
    ok = ram_file:close(R2),
    {HasP2, ok}.

%% ── 19. Deepened `inet`, `socket`, `gen_tcp`, `gen_udp` loopback ─────────────
h_net_and_sockets_deep() ->
    %% Pure inet address parsing & formatting
    {ok, {127, 0, 0, 1}} = inet:parse_ipv4_address("127.0.0.1"),
    "127.0.0.1" = inet:ntoa({127, 0, 0, 1}),
    {ok, {0, 0, 0, 0, 0, 0, 0, 1}} = inet:parse_ipv6_address("::1"),
    "::1" = inet:ntoa({0, 0, 0, 0, 0, 0, 0, 1}),
    %% Multi-chunk loopback TCP streaming + peername + sockname
    {ok, LS} = gen_tcp:listen(0, [binary, {active, false}]),
    {ok, Port} = inet:port(LS),
    {ok, CS} = gen_tcp:connect({127, 0, 0, 1}, Port, [binary, {active, false}]),
    {ok, AS} = gen_tcp:accept(LS),
    ok = gen_tcp:send(CS, <<"chunk1-">>),
    ok = gen_tcp:send(CS, <<"chunk2">>),
    {ok, <<"chunk1-chunk2">>} = gen_tcp:recv(AS, 13),
    ok = gen_tcp:close(CS), ok = gen_tcp:close(AS), ok = gen_tcp:close(LS),
    %% Multi-packet loopback UDP queue
    {ok, U1} = gen_udp:open(0, [binary, {active, false}]),
    {ok, U2} = gen_udp:open(0, [binary, {active, false}]),
    {ok, UP2} = inet:port(U2),
    ok = gen_udp:send(U1, {127, 0, 0, 1}, UP2, <<"p1">>),
    ok = gen_udp:send(U1, {127, 0, 0, 1}, UP2, <<"p2">>),
    {ok, {{127, 0, 0, 1}, _, <<"p1">>}} = gen_udp:recv(U2, 0),
    {ok, {{127, 0, 0, 1}, _, <<"p2">>}} = gen_udp:recv(U2, 0),
    ok = gen_udp:close(U1), ok = gen_udp:close(U2),
    ok.
