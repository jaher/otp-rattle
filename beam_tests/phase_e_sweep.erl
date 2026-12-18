-module(phase_e_sweep).
-export([
    probe_lists/0, probe_maps/0, probe_proplists/0, probe_queue/0,
    probe_ordsets/0, probe_orddict/0, probe_sets/0, probe_gb_sets/0,
    probe_gb_trees/0, probe_dict/0, probe_array/0, probe_base64/0,
    probe_math/0, probe_string/0, probe_binary/0, probe_digraph/0,
    probe_digraph_utils/0, probe_sofs/0, probe_rand/0, probe_uri_string/0,
    probe_unicode/0, probe_unicode_util/0, probe_json/0, probe_calendar/0,
    probe_io_lib/0, probe_erl_scan/0, probe_erl_parse/0, probe_erl_eval/0,
    probe_erl_bits/0, probe_filename/0, probe_ets/0, probe_timer/0,
    probe_gen_server/0, probe_supervisor/0, probe_gen_statem/0,
    probe_gen_event/0, probe_proc_lib/0, probe_epp/0, probe_erl_lint/0,
    probe_erl_pp/0, probe_beam_lib/0, probe_zip/0, probe_zstd/0,
    probe_math_extra/0, probe_error_handler/0, probe_os/0,
    probe_file/0, probe_re/0, probe_inet/0, probe_gen_tcp/0
]).

probe_lists() -> {lists:sort([3,1,2]), lists:foldl(fun(X,A)->X+A end, 0, [1,2,3,4])}.
probe_maps() -> maps:fold(fun(_K,V,A)->V+A end, 0, maps:map(fun(_K,V)->V*2 end, #{a=>1,b=>2})).
probe_proplists() -> {proplists:get_value(k, [{k, 42}]), proplists:get_bool(flag, [flag])}.
probe_queue() -> {V, _} = queue:out(queue:in(x, queue:new())), V.
probe_ordsets() -> ordsets:union([1,2], [2,3]).
probe_orddict() -> orddict:fetch(a, orddict:store(a, 9, orddict:new())).
probe_sets() -> lists:sort(sets:to_list(sets:union(sets:from_list([1,2]), sets:from_list([2,3])))).
probe_gb_sets() -> gb_sets:to_list(gb_sets:from_list([3,1,2])).
probe_gb_trees() -> gb_trees:get(k, gb_trees:enter(k, 7, gb_trees:empty())).
probe_dict() -> dict:fetch(x, dict:store(x, 5, dict:new())).
probe_array() -> array:get(1, array:set(1, 99, array:new(3, {default, 0}))).
probe_base64() -> base64:decode(base64:encode(<<"otp29">>)).
probe_math() -> math:sqrt(16.0) == 4.0.
probe_string() -> {string:length(<<"hello">>), string:uppercase("hi"), string:trim(" ok ")}.
probe_binary() -> {binary:part(<<"abcdef">>, 1, 3), binary:split(<<"a,b,c">>, <<",">>, [global])}.
probe_digraph() -> G = digraph:new(), V1 = digraph:add_vertex(G, a), V2 = digraph:add_vertex(G, b), _ = digraph:add_edge(G, V1, V2), P = digraph:get_path(G, V1, V2), digraph:delete(G), P.
probe_digraph_utils() -> G = digraph:new(), V1 = digraph:add_vertex(G, a), V2 = digraph:add_vertex(G, b), _ = digraph:add_edge(G, V1, V2), T = digraph_utils:topsort(G), digraph:delete(G), T.
probe_sofs() -> sofs:to_external(sofs:union(sofs:set([1,2]), sofs:set([2,3]))).
probe_rand() -> {N, _} = rand:uniform_s(100, rand:seed_s(exsss, {1,2,3})), N.
probe_uri_string() -> maps:get(host, uri_string:parse(<<"https://erlang.org/doc">>)).
probe_unicode() -> unicode:characters_to_binary(["ok-", 16#03BB]).
probe_unicode_util() -> unicode_util:gc(<<"ab">>).
probe_json() -> maps:get(<<"k">>, json:decode(iolist_to_binary(json:encode(#{k => 123})))).
probe_calendar() -> {calendar:day_of_the_week({2026, 12, 18}), calendar:is_leap_year(2024)}.
probe_io_lib() -> lists:flatten(io_lib:format("~s:~p", ["x", 7])).
probe_erl_scan() -> {ok, T, _} = erl_scan:string("1 + 2."), length(T).
probe_erl_parse() -> {ok, T, _} = erl_scan:string("1 + 2."), {ok, E} = erl_parse:parse_exprs(T), length(E).
probe_erl_eval() -> {ok, T, _} = erl_scan:string("6 * 7."), {ok, E} = erl_parse:parse_exprs(T), {value, V, _} = erl_eval:exprs(E, []), V.
probe_erl_bits() -> erl_bits:system_bitdefault().
probe_filename() -> {filename:join(["/a", "b.erl"]), filename:extension("b.erl")}.
probe_ets() -> T = ets:new(p_ets, [set]), ets:insert(T, {a, 1}), R = ets:lookup(T, a), ets:delete(T), R.
probe_timer() -> timer:seconds(3).
probe_gen_server() -> {ok, P} = gen_server:start_link(otp_counter_srv, 5, []), V = gen_server:call(P, {inc, 4}), ok = gen_server:stop(P), V.
probe_supervisor() -> {ok, S} = otp_counter_sup:start_link(), V = otp_counter_srv:inc(2), exit(S, shutdown), V.
probe_gen_statem() -> {ok, P} = gen_statem:start_link(otp_statem_srv, 0, []), V1 = gen_statem:call(P, inc), V2 = gen_statem:call(P, inc), ok = gen_statem:stop(P), {V1, V2}.
probe_gen_event() -> {ok, P} = gen_event:start_link(), ok = gen_event:add_handler(P, otp_event_hdl, 0), ok = gen_event:notify(P, {add, 7}), V = gen_event:call(P, otp_event_hdl, get), ok = gen_event:stop(P), V.
probe_proc_lib() -> Self = self(), _ = proc_lib:spawn(fun() -> Self ! ok end), receive ok -> ok end.
probe_epp() -> epp:default_encoding().
probe_erl_lint() -> erl_lint:is_guard_test({call, 1, {atom, 1, is_integer}, [{var, 1, 'X'}]}).
probe_erl_pp() -> {ok, T, _} = erl_scan:string("1 + 2."), {ok, [E]} = erl_parse:parse_exprs(T), lists:flatten(erl_pp:expr(E)).
probe_beam_lib() -> beam_lib:version(code:which(lists)).
probe_zip() -> zip:zip("a.zip", [{"a.txt", <<"hi">>}], [memory]).
probe_zstd() -> zstd:decompress(zstd:compress(<<"hello">>)).
probe_math_extra() -> math:pi() > 3.14.
probe_error_handler() -> error_handler:undefined_function(lists, reverse, [[1,2]]).
probe_os() -> os:type().
probe_file() -> file:get_cwd().
probe_re() -> re:run(<<"abc">>, <<"b">>).
probe_inet() -> inet:parse_address("127.0.0.1").
probe_gen_tcp() -> gen_tcp:listen(0, []).
