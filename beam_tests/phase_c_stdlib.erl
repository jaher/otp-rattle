-module(phase_c_stdlib).
-export([
    test_lists/0,
    test_maps/0,
    test_proplists/0,
    test_queue/0,
    test_ordsets/0,
    test_orddict/0,
    test_sets/0,
    test_gb_sets/0,
    test_gb_trees/0,
    test_dict/0,
    test_array/0,
    test_base64/0,
    test_math/0,
    test_string/0,
    test_binary/0,
    test_digraph/0,
    test_sofs/0,
    test_rand/0,
    test_uri_string/0,
    test_unicode/0,
    test_json/0
]).

test_lists() ->
    L = [3, 1, 4, 1, 5, 9, 2, 6],
    {
        lists:sort(L),
        lists:usort(L),
        lists:reverse(L),
        lists:map(fun(X) -> X * 2 end, [1, 2, 3]),
        lists:filter(fun(X) -> X > 3 end, L),
        lists:foldl(fun(X, Acc) -> X + Acc end, 0, L),
        lists:foldr(fun(X, Acc) -> [X | Acc] end, [], [a, b, c]),
        lists:zip([a, b, c], [1, 2, 3]),
        lists:flatten([[1, [2]], 3, [4, [5]]]),
        lists:seq(1, 5),
        lists:nth(3, [10, 20, 30, 40]),
        lists:keysort(2, [{a, 3}, {b, 1}, {c, 2}]),
        lists:partition(fun(X) -> X rem 2 =:= 0 end, [1, 2, 3, 4, 5]),
        lists:all(fun(X) -> X > 0 end, L),
        lists:any(fun(X) -> X =:= 9 end, L)
    }.

test_maps() ->
    M = maps:from_list([{a, 1}, {b, 2}, {c, 3}]),
    M2 = maps:map(fun(_K, V) -> V * 10 end, M),
    M3 = maps:filter(fun(_K, V) -> V >= 20 end, M2),
    Sum = maps:fold(fun(_K, V, Acc) -> V + Acc end, 0, M3),
    M4 = maps:merge(#{x => 1, b => 99}, M3),
    {
        lists:sort(maps:to_list(M3)),
        Sum,
        maps:get(b, M4),
        maps:find(x, M4),
        maps:find(missing, M4),
        maps:size(M4),
        maps:with([b, x], M4),
        maps:without([x], M4)
    }.

test_proplists() ->
    PL = [verbose, {timeout, 500}, {retry, 3}, {retry, 5}, {flag, false}],
    {
        proplists:get_value(timeout, PL),
        proplists:get_value(missing, PL, default),
        proplists:get_all_values(retry, PL),
        proplists:get_bool(verbose, PL),
        proplists:get_bool(flag, PL),
        lists:sort(proplists:get_keys(PL)),
        proplists:delete(retry, PL),
        proplists:to_map([{a, 1}, b])
    }.

test_queue() ->
    Q0 = queue:new(),
    Q1 = queue:in(a, queue:in(b, queue:in(c, Q0))),
    {{value, V1}, Q2} = queue:out(Q1),
    {{value, V2}, Q3} = queue:out_r(Q2),
    Q4 = queue:in_r(z, Q3),
    {V1, V2, queue:to_list(Q4), queue:len(Q4), queue:is_empty(Q0), queue:is_empty(Q4)}.

test_ordsets() ->
    S1 = ordsets:from_list([3, 1, 2, 2]),
    S2 = ordsets:from_list([2, 3, 4]),
    {
        ordsets:union(S1, S2),
        ordsets:intersection(S1, S2),
        ordsets:subtract(S1, S2),
        ordsets:is_element(2, S1),
        ordsets:is_subset([1, 3], S1),
        ordsets:size(S1)
    }.

test_orddict() ->
    D0 = orddict:new(),
    D1 = orddict:store(b, 2, orddict:store(a, 1, D0)),
    D2 = orddict:update_counter(a, 5, D1),
    D3 = orddict:erase(b, D2),
    {orddict:fetch(a, D2), orddict:find(b, D3), orddict:to_list(D2), orddict:size(D2)}.

test_sets() ->
    S1 = sets:from_list([1, 2, 3]),
    S2 = sets:from_list([2, 3, 4]),
    {
        lists:sort(sets:to_list(sets:union(S1, S2))),
        lists:sort(sets:to_list(sets:intersection(S1, S2))),
        lists:sort(sets:to_list(sets:subtract(S1, S2))),
        sets:is_element(3, S1),
        sets:size(S1)
    }.

test_gb_sets() ->
    S1 = gb_sets:from_list([5, 1, 3, 2, 4]),
    S2 = gb_sets:del_element(3, S1),
    {
        gb_sets:to_list(S2),
        gb_sets:smallest(S2),
        gb_sets:largest(S2),
        gb_sets:is_member(3, S2),
        gb_sets:is_member(4, S2),
        gb_sets:size(S2)
    }.

test_gb_trees() ->
    T0 = gb_trees:empty(),
    T1 = gb_trees:enter(k2, 20, gb_trees:enter(k1, 10, gb_trees:enter(k3, 30, T0))),
    T2 = gb_trees:update(k2, 200, T1),
    T3 = gb_trees:delete(k1, T2),
    {
        gb_trees:get(k2, T2),
        gb_trees:lookup(k1, T3),
        gb_trees:to_list(T3),
        gb_trees:size(T3),
        gb_trees:smallest(T2),
        gb_trees:largest(T2)
    }.

test_dict() ->
    D0 = dict:new(),
    D1 = dict:store(a, 1, dict:store(b, 2, dict:store(c, 3, D0))),
    D2 = dict:update_counter(b, 10, D1),
    {dict:fetch(b, D2), dict:find(z, D2), dict:size(D2), lists:sort(dict:to_list(D2))}.

test_array() ->
    A0 = array:new(5, {default, 0}),
    A1 = array:set(2, 42, array:set(4, 99, A0)),
    {array:get(0, A1), array:get(2, A1), array:get(4, A1), array:size(A1), array:to_list(A1)}.

test_base64() ->
    Enc = base64:encode(<<"Hello, BEAM in Rattle!">>),
    Dec = base64:decode(Enc),
    Enc2 = base64:encode(<<"a">>),
    Dec2 = base64:decode(Enc2),
    {Enc, Dec, Enc2, Dec2}.

test_math() ->
    Pi = math:pi(),
    S = math:sqrt(9.0),
    P = math:pow(2.0, 10.0),
    {Pi > 3.14, Pi < 3.15, S == 3.0, P == 1024.0}.

test_string() ->
    {
        string:length(<<"hello">>),
        string:reverse("abcde"),
        string:uppercase("hello"),
        string:lowercase("WORLD"),
        string:trim("  hi  "),
        string:split("a,b,c", ",", all),
        string:find("foobar", "bar")
    }.

test_binary() ->
    B = <<"abcdef">>,
    {
        binary:first(B),
        binary:last(B),
        binary:at(B, 2),
        binary:part(B, 1, 3),
        binary:copy(<<"ab">>, 3),
        binary:bin_to_list(B),
        binary:list_to_bin([65, 66, 67])
    }.

test_digraph() ->
    G = digraph:new(),
    V1 = digraph:add_vertex(G, a),
    V2 = digraph:add_vertex(G, b),
    V3 = digraph:add_vertex(G, c),
    _E1 = digraph:add_edge(G, V1, V2),
    _E2 = digraph:add_edge(G, V2, V3),
    Path = digraph:get_path(G, V1, V3),
    Top = digraph_utils:topsort(G),
    Acyclic = digraph_utils:is_acyclic(G),
    digraph:delete(G),
    {Path, Top, Acyclic}.

test_sofs() ->
    S1 = sofs:set([1, 2, 3]),
    S2 = sofs:set([2, 3, 4]),
    U = sofs:to_external(sofs:union(S1, S2)),
    I = sofs:to_external(sofs:intersection(S1, S2)),
    R = sofs:relation([{a, 1}, {b, 2}, {a, 3}]),
    Dom = sofs:to_external(sofs:domain(R)),
    {U, I, Dom}.

test_rand() ->
    S0 = rand:seed_s(exsss, {1, 2, 3}),
    {N1, S1} = rand:uniform_s(100, S0),
    {N2, _S2} = rand:uniform_s(100, S1),
    {N1 >= 1, N1 =< 100, N2 >= 1, N2 =< 100, N1, N2}.

test_uri_string() ->
    M = uri_string:parse(<<"https://example.com:8080/a/b?x=1#frag">>),
    Re = uri_string:recompose(M),
    {maps:get(scheme, M), maps:get(host, M), maps:get(port, M), maps:get(path, M), Re}.

test_unicode() ->
    B = unicode:characters_to_binary(["hello ", 16#03BB, <<" world">>]),
    L = unicode:characters_to_list(B),
    {B, L}.

test_json() ->
    Enc = iolist_to_binary(json:encode(#{a => 1, b => [true, false, null, <<"hi">>]})),
    Dec = json:decode(Enc),
    {Dec, maps:get(<<"a">>, Dec), maps:get(<<"b">>, Dec)}.
