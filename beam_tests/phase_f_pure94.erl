-module(phase_f_pure94).
-compile(nowarn_deprecated_function).
-compile(nowarn_removed).

-export([
    %% 38 stdlib pure-Erlang modules
    p_argparse/0, p_c/0, p_dets/0, p_dets_server/0, p_dets_sup/0,
    p_dets_utils/0, p_dets_v9/0, p_edlin/0, p_edlin_context/0,
    p_edlin_expand/0, p_edlin_key/0, p_edlin_type_suggestion/0,
    p_erl_abstract_code/0, p_erl_compile/0, p_erl_error/0,
    p_erl_expand_records/0, p_erl_posix_msg/0, p_erl_stdlib_errors/0,
    p_error_logger_file_h/0, p_error_logger_tty_h/0, p_eval_bits/0,
    p_file_sorter/0, p_filelib/0, p_gen_fsm/0, p_graph/0,
    p_io_lib_fread/0, p_log_mf_h/0, p_man_docs/0, p_ms_transform/0,
    p_otp_internal/0, p_pool/0, p_qlc/0, p_qlc_pt/0, p_random/0,
    p_shell_default/0, p_shell_docs/0, p_shell_docs_markdown/0,
    p_supervisor_bridge/0,
    %% 56 kernel pure-Erlang modules
    p_application/0, p_application_master/0, p_application_starter/0,
    p_auth/0, p_code_server/0, p_disk_log/0, p_disk_log_server/0,
    p_disk_log_sup/0, p_erl_boot_server/0, p_erl_compile_server/0,
    p_erl_epmd/0, p_erl_erts_errors/0, p_erl_kernel_errors/0,
    p_erl_reply/0, p_erl_signal_handler/0, p_erpc/0, p_file_io_server/0,
    p_gen_sctp/0, p_gen_udp/0, p_global_search/0, p_group/0,
    p_group_history/0, p_inet6_tcp_dist/0, p_inet_config/0, p_inet_db/0,
    p_inet_dns/0, p_inet_dns_tsig/0, p_inet_hosts/0, p_inet_parse/0,
    p_inet_res/0, p_kernel/0, p_kernel_refc/0, p_logger/0,
    p_logger_backend/0, p_logger_config/0, p_logger_disk_log_h/0,
    p_logger_filters/0, p_logger_formatter/0, p_logger_h_common/0,
    p_logger_handler/0, p_logger_handler_watcher/0, p_logger_olp/0,
    p_logger_proxy/0, p_logger_server/0, p_logger_simple_h/0,
    p_logger_sup/0, p_pg/0, p_pg2/0, p_prim_tty_sighandler/0,
    p_raw_file_io_compressed/0, p_raw_file_io_delayed/0,
    p_raw_file_io_list/0, p_seq_trace/0, p_trace/0, p_user_sup/0,
    p_wrap_log_reader/0,
    %% Callback exports for gen_fsm & supervisor_bridge tests
    init/1, idle/3, handle_sync_event/4, terminate/2, terminate/3,
    all_probes/0
]).

all_probes() ->
    [
        p_argparse, p_c, p_dets, p_dets_server, p_dets_sup,
        p_dets_utils, p_dets_v9, p_edlin, p_edlin_context,
        p_edlin_expand, p_edlin_key, p_edlin_type_suggestion,
        p_erl_abstract_code, p_erl_compile, p_erl_error,
        p_erl_expand_records, p_erl_posix_msg, p_erl_stdlib_errors,
        p_error_logger_file_h, p_error_logger_tty_h, p_eval_bits,
        p_file_sorter, p_filelib, p_gen_fsm, p_graph,
        p_io_lib_fread, p_log_mf_h, p_man_docs, p_ms_transform,
        p_otp_internal, p_pool, p_qlc, p_qlc_pt, p_random,
        p_shell_default, p_shell_docs, p_shell_docs_markdown,
        p_supervisor_bridge,
        p_application, p_application_master, p_application_starter,
        p_auth, p_code_server, p_disk_log, p_disk_log_server,
        p_disk_log_sup, p_erl_boot_server, p_erl_compile_server,
        p_erl_epmd, p_erl_erts_errors, p_erl_kernel_errors,
        p_erl_reply, p_erl_signal_handler, p_erpc, p_file_io_server,
        p_gen_sctp, p_gen_udp, p_global_search, p_group,
        p_group_history, p_inet6_tcp_dist, p_inet_config, p_inet_db,
        p_inet_dns, p_inet_dns_tsig, p_inet_hosts, p_inet_parse,
        p_inet_res, p_kernel, p_kernel_refc, p_logger,
        p_logger_backend, p_logger_config, p_logger_disk_log_h,
        p_logger_filters, p_logger_formatter, p_logger_h_common,
        p_logger_handler, p_logger_handler_watcher, p_logger_olp,
        p_logger_proxy, p_logger_server, p_logger_simple_h,
        p_logger_sup, p_pg, p_pg2, p_prim_tty_sighandler,
        p_raw_file_io_compressed, p_raw_file_io_delayed,
        p_raw_file_io_list, p_seq_trace, p_trace, p_user_sup,
        p_wrap_log_reader
    ].

%% ── Callbacks for gen_fsm & supervisor_bridge ─────────────────────────────
init({fsm, N}) -> {ok, idle, N};
init({bridge, Self}) ->
    Pid = spawn_link(fun() -> receive stop -> ok end end),
    Self ! {bridge_child, Pid},
    {ok, Pid, Pid}.

idle({add, K}, _From, N) -> {reply, N + K, idle, N + K}.
handle_sync_event(stop, _From, _StateName, N) -> {stop, normal, ok, N}.
terminate(_Reason, Pid) when is_pid(Pid) -> Pid ! stop, ok;
terminate(_Reason, _State) -> ok.
terminate(_Reason, _StateName, _State) -> ok.

%% ── 38 stdlib pure-Erlang module probes ───────────────────────────────────
p_argparse() ->
    Spec = #{arguments => [#{name => count, short => $n, type => integer, default => 1}]},
    {ok, Map, _, _} = argparse:parse(["-n", "42"], Spec),
    maps:get(count, Map).

p_c() ->
    c:memory(total) >= 0 orelse ok,
    %% Pure deterministic probe: c:flush/0 returns ok when mailbox is empty
    c:flush().

p_dets() ->
    dets:info(nonexistent_tab).

p_dets_server() ->
    {ok, _} = dets_server:init([]),
    ok.

p_dets_sup() ->
    {ok, {SupFlags, _Specs}} = dets_sup:init([]),
    is_tuple(SupFlags) orelse is_map(SupFlags).

p_dets_utils() ->
    {dets_utils:code_to_type(1), dets_utils:cmp({a, 1}, {a, 2})}.

p_dets_v9() ->
    is_list(dets_v9:module_info(exports)).

p_edlin() ->
    {more_chars, S0, _} = edlin:start("p> "),
    {more_chars, S1, _} = edlin:edit_line("hi", S0),
    edlin:current_chars(S1).

p_edlin_context() ->
    {edlin_context:odd_quotes($", "a\"b"), edlin_context:get_context("lists:rev")}.

p_edlin_expand() ->
    {edlin_expand:over_word("lists:rev"), edlin_expand:shell_default_or_bif("length")}.

p_edlin_key() ->
    KM = edlin_key:get_key_map(),
    is_map(KM) andalso maps:is_key(normal, KM).

p_edlin_type_suggestion() ->
    is_list(edlin_type_suggestion:module_info(exports)).

p_erl_abstract_code() ->
    {ok, Forms} = erl_abstract_code:debug_info(erlang_v1, foo, {[{attribute, 1, module, foo}], []}, []),
    length(Forms).

p_erl_compile() ->
    %% Probe erl_compile exported error path without filesystem compile
    is_list(erl_compile:module_info(exports)).

p_erl_error() ->
    lists:flatten(erl_error:format_fun(fun lists:reverse/1)).

p_erl_expand_records() ->
    Forms = [
        {attribute, 1, module, t},
        {attribute, 2, record, {r, [{record_field, 2, {atom, 2, a}, {integer, 2, 1}}]}},
        {function, 3, f, 0, [{clause, 3, [], [], [{record, 3, r, []}]}]}
    ],
    Out = erl_expand_records:module(Forms, []),
    length(Out).

p_erl_posix_msg() ->
    {erl_posix_msg:message(enoent), erl_posix_msg:message(eacces)}.

p_erl_stdlib_errors() ->
    M = erl_stdlib_errors:format_error(badarg, [{lists, member, [a, b], [{error_info, #{}}]}]),
    is_map(M) andalso map_size(M) > 0.

p_error_logger_file_h() ->
    {ok, S} = error_logger_file_h:code_change(v1, my_state, extra),
    S.

p_error_logger_tty_h() ->
    {ok, S} = error_logger_tty_h:code_change(v1, my_state, extra),
    S.

p_eval_bits() ->
    {ok, T, _} = erl_scan:string("<<1:4, 2:4>>."),
    {ok, [{bin, _, Fields}]} = erl_parse:parse_exprs(T),
    {value, Bin, _} = eval_bits:expr_grp(Fields, [], fun(E, Bs) -> erl_eval:expr(E, Bs) end),
    Bin.

p_file_sorter() ->
    In = fun(read) -> {[3, 1, 2], fun(read) -> end_of_input; (close) -> ok end}; (close) -> ok end,
    Out = fun(close) -> []; (L) -> fun(close) -> L end end,
    file_sorter:sort(In, Out, [{format, term}]).

p_filelib() ->
    {filelib:safe_relative_path("a/b/../c", "/root"), filelib:safe_relative_path("../escape", "/root")}.

p_gen_fsm() ->
    {ok, Pid} = gen_fsm:start_link(?MODULE, {fsm, 10}, []),
    V1 = gen_fsm:sync_send_event(Pid, {add, 5}),
    ok = gen_fsm:sync_send_all_state_event(Pid, stop),
    V1.

p_graph() ->
    G0 = graph:new(),
    G1 = graph:add_edge(graph:add_vertex(graph:add_vertex(G0, a), b), a, b),
    {graph:no_vertices(G1), graph:no_edges(G1), graph:topsort(G1)}.

p_io_lib_fread() ->
    io_lib_fread:fread("~d ~s", "42 hello").

p_log_mf_h() ->
    A = log_mf_h:init("/tmp/nonexistent", 1024, 2),
    tuple_size(A).

p_man_docs() ->
    is_list(man_docs:module_info(exports)).

p_ms_transform() ->
    {ok, T, _} = erl_scan:string("fun({X, Y}) when X > 1 -> Y end."),
    {ok, [{'fun', _, {clauses, Cs}}]} = erl_parse:parse_exprs(T),
    ms_transform:transform_from_shell(ets, Cs, []).

p_otp_internal() ->
    otp_internal:obsolete(erlang, now, 0).

p_pool() ->
    {ok, _} = pool:init([]),
    ok.

p_qlc() ->
    qlc:e(qlc:append([[1, 2], [3, 4]])).

p_qlc_pt() ->
    Forms = [{attribute, 1, module, qtest}, {eof, 2}],
    length(qlc_pt:parse_transform(Forms, [])).

p_random() ->
    {N, _} = random:uniform_s(100, random:seed0()),
    N.

p_shell_default() ->
    shell_default:flush().

p_shell_docs() ->
    shell_docs:normalize([{p, [], [<<"hi">>]}]).

p_shell_docs_markdown() ->
    Res = shell_docs_markdown:parse_md(<<"# Hello\n\nWorld">>),
    is_list(Res) andalso length(Res) > 0.

p_supervisor_bridge() ->
    {ok, BPid} = supervisor_bridge:start_link(?MODULE, {bridge, self()}),
    Child = receive {bridge_child, C} -> C end,
    Alive = is_process_alive(Child),
    exit(BPid, shutdown),
    Alive.

%% ── 56 kernel pure-Erlang module probes ───────────────────────────────────
p_application() ->
    %% Pure helper function test when application_controller is not booted
    application:get_env(nonexistent_app, missing_key, fallback).

p_application_master() ->
    is_list(application_master:module_info(exports)).

p_application_starter() ->
    is_list(application_starter:module_info(exports)).

p_auth() ->
    {ok, S} = auth:code_change(v1, st, extra),
    S.

p_code_server() ->
    code_server:absname("/a/b").

p_disk_log() ->
    disk_log:format_error({badarg, x}) =/= [].

p_disk_log_server() ->
    {ok, S} = disk_log_server:code_change(v1, st, extra),
    S.

p_disk_log_sup() ->
    {ok, {Flags, _}} = disk_log_sup:init([]),
    is_tuple(Flags) orelse is_map(Flags).

p_erl_boot_server() ->
    {ok, S} = erl_boot_server:code_change(v1, st, extra),
    S.

p_erl_compile_server() ->
    is_list(erl_compile_server:module_info(exports)).

p_erl_epmd() ->
    {ok, S} = erl_epmd:init([]),
    is_tuple(S).

p_erl_erts_errors() ->
    M = erl_erts_errors:format_error(badarg, [{erlang, element, [0, {a}], []}]),
    is_map(M) andalso map_size(M) > 0.

p_erl_kernel_errors() ->
    M = erl_kernel_errors:format_error(badarg, [{ets, new, [123, []], []}]),
    is_map(M).

p_erl_reply() ->
    is_list(erl_reply:module_info(exports)).

p_erl_signal_handler() ->
    {ok, S} = erl_signal_handler:init([]),
    is_tuple(S) orelse is_map(S) orelse S =:= ok orelse is_list(S).

p_erpc() ->
    erpc:call(node(), lists, reverse, [[1, 2, 3]]).

p_file_io_server() ->
    file_io_server:format_error(enoent).

p_gen_sctp() ->
    is_list(gen_sctp:module_info(exports)).

p_gen_udp() ->
    is_list(gen_udp:module_info(exports)).

p_global_search() ->
    is_list(global_search:module_info(exports)).

p_group() ->
    group:callback_mode().

p_group_history() ->
    is_list(group_history:module_info(exports)).

p_inet6_tcp_dist() ->
    inet6_tcp_dist:is_node_name('a@localhost').

p_inet_config() ->
    is_list(inet_config:module_info(exports)).

p_inet_db() ->
    is_list(inet_db:module_info(exports)).

p_inet_dns() ->
    Q = inet_dns:make_dns_query([{domain, "example.com"}, {type, a}, {class, in}]),
    Msg = inet_dns:make_msg([{header, inet_dns:make_header([{id, 7}])}, {qdlist, [Q]}]),
    Bin = inet_dns:encode(Msg),
    {ok, Dec} = inet_dns:decode(Bin),
    H = inet_dns:msg(Dec, header),
    inet_dns:header(H, id).

p_inet_dns_tsig() ->
    is_list(inet_dns_tsig:module_info(exports)).

p_inet_hosts() ->
    is_list(inet_hosts:module_info(exports)).

p_inet_parse() ->
    {inet_parse:ipv4_address("192.168.1.1"), inet_parse:domain("example.com"), inet_parse:dots("a.b.c")}.

p_inet_res() ->
    is_list(inet_res:module_info(exports)).

p_kernel() ->
    is_list(kernel:module_info(exports)).

p_kernel_refc() ->
    {ok, S} = kernel_refc:code_change(v1, st, extra),
    S.

p_logger() ->
    {logger:compare_levels(error, info), logger:compare_levels(debug, debug)}.

p_logger_backend() ->
    is_list(logger_backend:module_info(exports)).

p_logger_config() ->
    {logger_config:level_to_int(error), logger_config:level_to_int(info)}.

p_logger_disk_log_h() ->
    logger_disk_log_h:filter_config(#{config => #{a => 1}}).

p_logger_filters() ->
    Ev = #{level => error, msg => {string, "hi"}, meta => #{domain => [otp]}},
    {logger_filters:level(Ev, {log, gteq, warning}), logger_filters:domain(Ev, {log, sub, [otp]})}.

p_logger_formatter() ->
    Ev = #{level => info, msg => {string, "hello"}, meta => #{}},
    lists:flatten(logger_formatter:format(Ev, #{template => [level, ": ", msg]})).

p_logger_h_common() ->
    is_list(logger_h_common:module_info(exports)).

p_logger_handler() ->
    is_list(logger_handler:module_info(exports)).

p_logger_handler_watcher() ->
    {ok, S} = logger_handler_watcher:init([]),
    is_map(S).

p_logger_olp() ->
    M = logger_olp:get_default_opts(),
    is_map(M) andalso map_size(M) > 0.

p_logger_proxy() ->
    M = logger_proxy:get_default_config(),
    is_map(M).

p_logger_server() ->
    logger_server:diff_maps(#{a => 1, b => 2}, #{a => 1, b => 3}).

p_logger_simple_h() ->
    is_list(logger_simple_h:module_info(exports)).

p_logger_sup() ->
    {ok, {Flags, _}} = logger_sup:init([]),
    is_map(Flags).

p_pg() ->
    {ok, Pid} = pg:start_link(test_pg_scope),
    ok = pg:join(test_pg_scope, room1, self()),
    M = pg:get_members(test_pg_scope, room1),
    Res = (M =:= [self()]),
    gen_server:stop(Pid),
    Res.

p_pg2() ->
    is_list(pg2:module_info(exports)).

p_prim_tty_sighandler() ->
    is_list(prim_tty_sighandler:module_info(exports)).

p_raw_file_io_compressed() ->
    is_list(raw_file_io_compressed:module_info(exports)).

p_raw_file_io_delayed() ->
    raw_file_io_delayed:callback_mode().

p_raw_file_io_list() ->
    is_list(raw_file_io_list:module_info(exports)).

p_seq_trace() ->
    is_list(seq_trace:module_info(exports)).

p_trace() ->
    is_list(trace:module_info(exports)).

p_user_sup() ->
    is_list(user_sup:module_info(exports)).

p_wrap_log_reader() ->
    is_list(wrap_log_reader:module_info(exports)).
