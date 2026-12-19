-module(phase_j_wave3e_native).
-export([
    test_seq_trace/0,
    test_trace/0,
    test_inet_parse/0,
    test_erl_error/0,
    test_erl_erts_errors/0,
    test_erl_kernel_errors/0,
    test_erl_stdlib_errors/0
]).

test_seq_trace() ->
    %% Clean initial state
    R0 = {seq_trace:get_token(), seq_trace:get_token(label), seq_trace:get_system_tracer()},
    %% Spawn a separate system tracer process to receive print trace messages
    Parent = self(),
    Tracer = spawn(fun() ->
        Parent ! tracer_ready,
        receive
            {seq_trace, 42, {print, {_Prev, _Curr}, _From, _, hello_seq}} ->
                Parent ! got_seq_print
        after 500 ->
            Parent ! no_seq_print
        end
    end),
    receive tracer_ready -> ok end,
    OldTr = seq_trace:set_system_tracer(Tracer),
    IsTr = seq_trace:get_system_tracer() =:= Tracer,
    L0 = seq_trace:set_token(label, 42),
    P0 = seq_trace:set_token(print, true),
    S0 = seq_trace:set_token(send, true),
    GL = seq_trace:get_token(label),
    GP = seq_trace:get_token(print),
    GS = seq_trace:get_token(send),
    ok = seq_trace:print(42, hello_seq),
    Tok = seq_trace:get_token(),
    OldTok = seq_trace:set_token([]),
    AfterClr = seq_trace:get_token(),
    PrintRecv = receive X -> X after 500 -> timeout end,
    ResetRes = seq_trace:reset_trace(),
    _ = seq_trace:set_system_tracer(false),
    {
        R0, OldTr, IsTr, L0, P0, S0, GL, GP, GS, PrintRecv,
        tuple_size(Tok), element(2, Tok),
        tuple_size(OldTok), AfterClr, ResetRes,
        seq_trace:get_system_tracer(),
        length(seq_trace:module_info(exports))
    }.

test_trace() ->
    S = trace:session_create(w3e_sess, self(), []),
    NProc = trace:process(S, self(), true, [call, send]),
    FInfo = trace:info(S, self(), flags),
    TInfo = trace:info(S, self(), tracer),
    SInfoSelf = trace:session_info(self()),
    SInfoAll = trace:session_info(all),
    NFunc = trace:function(S, {lists, reverse, 1}, true, [local]),
    NSend = trace:send(S, true, []),
    NRecv = trace:recv(S, true, []),
    SysOk = trace:system(S, long_gc, 500),
    DRef = trace:delivered(S, self()),
    DGot = receive {trace_delivered, P, R} when P =:= self(), R =:= DRef -> ok after 200 -> timeout end,
    Des1 = trace:session_destroy(S),
    Des2 = trace:session_destroy(S),
    {
        NProc,
        element(1, FInfo),
        lists:sort(element(2, FInfo)),
        element(1, TInfo),
        element(2, TInfo) =:= self(),
        length(SInfoSelf) >= 1,
        length(SInfoAll) >= 1,
        NFunc >= 1,
        NSend, NRecv, SysOk, DGot, Des1, Des2,
        length(trace:module_info(exports))
    }.

test_inet_parse() ->
    %% IPv4 & IPv4-strict
    V4 = {
        inet_parse:ipv4_address("127.0.0.1"),
        inet_parse:ipv4_address("127.1"),
        inet_parse:ipv4_address("0x7f.0.0.1"),
        inet_parse:ipv4_address("0177.0.0.1"),
        inet_parse:ipv4_address("999.0.0.1"),
        inet_parse:ipv4strict_address("192.168.1.10"),
        inet_parse:ipv4strict_address("127.1"),
        inet_parse:ipv4strict_address("01.2.3.4"),
        inet_parse:ipv4strict_address("0.0.0.0")
    },
    %% IPv6 & IPv6-strict & address/strict_address & ntoa
    V6 = {
        inet_parse:ipv6strict_address("::"),
        inet_parse:ipv6strict_address("::1"),
        inet_parse:ipv6strict_address("2001:db8::1"),
        inet_parse:ipv6strict_address("::ffff:192.0.2.128"),
        inet_parse:ipv6strict_address("fe80::1%02"),
        inet_parse:ipv6strict_address("2001:db8:::1"),
        inet_parse:ipv6_address("127.0.0.1"),
        inet_parse:address("10.0.0.1"),
        inet_parse:address("2001:db8::ff00:42:8329"),
        inet_parse:strict_address("10.0.0.1"),
        inet_parse:strict_address("10.1"),
        inet_parse:ntoa({127, 0, 0, 1}),
        inet_parse:ntoa({0, 0, 0, 0, 0, 0, 0, 0}),
        inet_parse:ntoa({0, 0, 0, 0, 0, 0, 0, 1}),
        inet_parse:ntoa({0, 0, 0, 0, 0, 16#ffff, 16#c000, 16#0280}),
        inet_parse:ntoa({16#2001, 16#db8, 0, 0, 0, 0, 0, 1}),
        inet_parse:ntoa({16#fe80, 2, 0, 0, 0, 0, 0, 1}),
        inet_parse:ntoa(bad)
    },
    %% dots, domain, visible_string, split_line
    Helpers = {
        inet_parse:dots("a.b.c"),
        inet_parse:dots("a.b."),
        inet_parse:dots("abc"),
        inet_parse:domain("example.com"),
        inet_parse:domain("127.0.0.1"),
        inet_parse:domain("-bad.com"),
        inet_parse:domain(""),
        inet_parse:visible_string("abc!~"),
        inet_parse:visible_string("abc def"),
        inet_parse:split_line("  foo\tbar # comment\n")
    },
    %% All 11 Unix config parsers via {chars, ...}
    Cfgs = {
        inet_parse:hosts({chars, "127.0.0.1 localhost myhost # loop\n::1 ip6-localhost\n"}),
        inet_parse:protocols({chars, "tcp 6 TCP\nudp 17 UDP\n"}),
        inet_parse:netmasks({chars, "10.0.0.0 255.0.0.0\n"}),
        inet_parse:networks({chars, "loopback 127\n"}),
        inet_parse:services({chars, "http 80/tcp www\ndomain 53/udp\n"}),
        inet_parse:rpc({chars, "portmapper 100000 portmap sunrpc\n"}),
        inet_parse:resolv({chars, "domain example.com\nnameserver 8.8.8.8\nsearch a.com b.com\nlookup file dns\n"}),
        inet_parse:host_conf_linux({chars, "order hosts,bind\n"}),
        inet_parse:host_conf_freebsd({chars, "hosts\nbind\n"}),
        inet_parse:host_conf_bsdos({chars, "hosts local,continue,bind\n"}),
        inet_parse:nsswitch_conf({chars, "hosts: files dns\n"}),
        length(inet_parse:module_info(exports))
    },
    {V4, V6, Helpers, Cfgs}.

test_erl_error() ->
    {
        erl_error:behaviour_info(callbacks),
        erl_error:behaviour_info(optional_callbacks),
        unicode:characters_to_binary(erl_error:format_exception(error, badarg, [{lists, reverse, [123], []}])),
        unicode:characters_to_binary(erl_error:format_exception(error, {badmatch, 42}, [{foo, bar, 2, [{file, "foo.erl"}, {line, 10}]}])),
        unicode:characters_to_binary(erl_error:format_exception(error, undef, [{no_mod, no_fn, [1, 2], []}])),
        unicode:characters_to_binary(erl_error:format_exception(exit, normal, [])),
        unicode:characters_to_binary(erl_error:format_exception(throw, boom, [])),
        unicode:characters_to_binary(erl_error:format_fun(fun lists:reverse/1)),
        unicode:characters_to_binary(erl_error:format_call(1, {foo, bar}, [1, a], fun(T, _) -> io_lib:write(T) end)),
        unicode:characters_to_binary(erl_error:format_stacktrace(1, [{foo, bar, 2, [{file, "foo.erl"}, {line, 10}]}], fun(_, _, _) -> false end, fun(T, _) -> io_lib:write(T) end)),
        length(erl_error:module_info(exports))
    }.

test_erl_erts_errors() ->
    {
        erl_erts_errors:format_error(badarg, [{erlang, atom_to_list, [123], []}]),
        erl_erts_errors:format_error(badarg, [{erlang, length, [not_list], []}]),
        erl_erts_errors:format_error(badarg, [{erlang, element, [0, {a}], []}]),
        erl_erts_errors:format_error(badarg, [{erlang, tuple_size, [not_tup], []}]),
        erl_erts_errors:format_error(badarg, [{erlang, map_size, [not_map], []}]),
        erl_erts_errors:format_bs_fail(badarg, [{m, f, 0, [{error_info, #{cause => {1, integer, type, not_int}}}]}]),
        length(erl_erts_errors:module_info(exports))
    }.

test_erl_kernel_errors() ->
    {
        erl_kernel_errors:format_error(badarg, [{os, getenv, [123], []}]),
        erl_kernel_errors:format_error(badarg, [{code, get_debug_info, [123], []}]),
        length(erl_kernel_errors:module_info(exports))
    }.

test_erl_stdlib_errors() ->
    {
        erl_stdlib_errors:format_error(badarg, [{binary, at, [123, -1], []}]),
        erl_stdlib_errors:format_error(badarg, [{lists, keyfind, [a, 0, not_list], []}]),
        erl_stdlib_errors:format_error(badarg, [{maps, get, [k, not_map], []}]),
        length(erl_stdlib_errors:module_info(exports))
    }.
