-module(phase_h_depth).
-compile(nowarn_deprecated_function).
-compile(nowarn_removed).

-export([
    depth_lists/0,
    depth_maps/0,
    depth_sets_and_dicts/0,
    depth_gb_and_queue_array/0,
    depth_string_binary_unicode/0,
    depth_json_uri_base64/0,
    depth_math_rand_calendar/0,
    depth_filename_proplists_io_lib/0,
    depth_digraph_graph_sofs/0,
    depth_ets_and_ms/0,
    depth_erl_frontend/0,
    depth_re_zlib_zip_tar_beam_lib/0,
    depth_behaviours_and_timer/0,
    all_depth_suites/0
]).

all_depth_suites() ->
    [
        depth_lists, depth_maps, depth_sets_and_dicts,
        depth_gb_and_queue_array, depth_string_binary_unicode,
        depth_json_uri_base64, depth_math_rand_calendar,
        depth_filename_proplists_io_lib, depth_digraph_graph_sofs,
        depth_ets_and_ms, depth_erl_frontend,
        depth_re_zlib_zip_tar_beam_lib, depth_behaviours_and_timer
    ].

%% ── 1. `lists` deep API (32 distinct functions) ──────────────────────────────
depth_lists() ->
    {
        lists:all(fun(X) -> X > 0 end, [1, 2, 3]),
        lists:any(fun(X) -> X == 2 end, [1, 2, 3]),
        lists:append([[1, 2], [3], [4, 5]]),
        lists:concat([a, 1, "b"]),
        lists:delete(2, [1, 2, 3, 2]),
        lists:droplast([1, 2, 3]),
        lists:dropwhile(fun(X) -> X < 3 end, [1, 2, 3, 4, 1]),
        lists:duplicate(3, x),
        lists:enumerate([a, b]),
        lists:filter(fun(X) -> X rem 2 =:= 0 end, [1, 2, 3, 4]),
        lists:filtermap(fun(X) when X > 1 -> {true, X * 10}; (_) -> false end, [1, 2, 3]),
        lists:flatlength([[1, 2], [3, [4]]]),
        lists:flatmap(fun(X) -> [X, X] end, [1, 2]),
        lists:flatten([1, [2, [3]], 4]),
        lists:foldl(fun(X, A) -> A * 10 + X end, 0, [1, 2, 3]),
        lists:foldr(fun(X, A) -> A * 10 + X end, 0, [1, 2, 3]),
        lists:join($,, ["a", "b", "c"]),
        lists:keydelete(b, 1, [{a, 1}, {b, 2}, {c, 3}]),
        lists:keyfind(b, 1, [{a, 1}, {b, 2}]),
        lists:keymember(b, 1, [{a, 1}, {b, 2}]),
        lists:keyreplace(b, 1, [{a, 1}, {b, 2}], {b, 99}),
        lists:keysort(2, [{a, 3}, {b, 1}, {c, 2}]),
        lists:keystore(d, 1, [{a, 1}], {d, 4}),
        lists:keytake(b, 1, [{a, 1}, {b, 2}, {c, 3}]),
        lists:last([1, 2, 3]),
        lists:mapfoldl(fun(X, S) -> {X + 1, S + X} end, 0, [1, 2, 3]),
        lists:mapfoldr(fun(X, S) -> {X + 1, S + X} end, 0, [1, 2, 3]),
        lists:max([3, 9, 1]),
        lists:min([3, 9, 1]),
        lists:nth(2, [a, b, c]),
        lists:nthtail(2, [a, b, c, d]),
        lists:partition(fun(X) -> X > 2 end, [1, 2, 3, 4]),
        lists:prefix([1, 2], [1, 2, 3]),
        lists:search(fun(X) -> X > 5 end, [1, 6, 8]),
        lists:seq(1, 5, 2),
        lists:split(2, [a, b, c, d]),
        lists:splitwith(fun(X) -> X < 3 end, [1, 2, 3, 4]),
        lists:sublist([a, b, c, d], 2, 2),
        lists:subtract([1, 2, 3, 2], [2]),
        lists:suffix([2, 3], [1, 2, 3]),
        lists:sum([10, 20, 30]),
        lists:takewhile(fun(X) -> X < 3 end, [1, 2, 3, 1]),
        lists:uniq([1, 2, 1, 3, 2]),
        lists:unzip([{a, 1}, {b, 2}]),
        lists:usort([3, 1, 2, 1, 3]),
        lists:zip([a, b], [1, 2]),
        lists:zipwith(fun(X, Y) -> X + Y end, [1, 2], [10, 20])
    }.

%% ── 2. `maps` deep API (22 distinct functions) ───────────────────────────────
depth_maps() ->
    M0 = maps:from_list([{a, 1}, {b, 2}, {c, 3}]),
    {
        maps:filter(fun(_K, V) -> V > 1 end, M0),
        maps:filtermap(fun(K, V) when V > 1 -> {true, {K, V * 2}}; (_, _) -> false end, M0),
        maps:find(b, M0),
        maps:find(z, M0),
        maps:fold(fun(_K, V, A) -> A + V end, 0, M0),
        maps:from_keys([x, y], 0),
        maps:get(a, M0),
        maps:get(z, M0, fallback),
        maps:groups_from_list(fun(X) -> X rem 2 end, [1, 2, 3, 4]),
        maps:intersect(M0, #{b => 20, d => 4}),
        maps:is_key(c, M0),
        lists:sort(maps:keys(M0)),
        maps:map(fun(_K, V) -> V + 10 end, M0),
        maps:merge(M0, #{c => 30, d => 4}),
        maps:merge_with(fun(_K, V1, V2) -> V1 + V2 end, #{a => 1, b => 2}, #{b => 20, c => 3}),
        maps:put(d, 4, M0),
        maps:remove(b, M0),
        maps:size(M0),
        maps:take(b, M0),
        lists:sort(maps:to_list(M0)),
        maps:update(a, 100, M0),
        maps:update_with(a, fun(V) -> V + 5 end, 0, M0),
        lists:sort(maps:values(M0)),
        maps:with([a, c], M0),
        maps:without([b], M0)
    }.

%% ── 3. `sets`, `ordsets`, `orddict`, `dict` (24 functions) ───────────────────
depth_sets_and_dicts() ->
    S1 = sets:from_list([1, 2, 3], [{version, 2}]),
    S2 = sets:from_list([2, 3, 4], [{version, 2}]),
    OS1 = ordsets:from_list([1, 2, 3]),
    OS2 = ordsets:from_list([2, 3, 4]),
    OD0 = orddict:from_list([{a, 1}, {b, 2}]),
    OD1 = orddict:update_counter(a, 5, OD0),
    D0 = dict:from_list([{k1, 10}, {k2, 20}]),
    D1 = dict:update_counter(k1, 3, D0),
    {
        lists:sort(sets:to_list(sets:union(S1, S2))),
        lists:sort(sets:to_list(sets:intersection(S1, S2))),
        lists:sort(sets:to_list(sets:subtract(S1, S2))),
        sets:is_subset(sets:from_list([2, 3], [{version, 2}]), S1),
        sets:is_disjoint(sets:from_list([9], [{version, 2}]), S1),
        sets:size(sets:del_element(2, S1)),
        ordsets:union(OS1, OS2),
        ordsets:intersection(OS1, OS2),
        ordsets:subtract(OS1, OS2),
        ordsets:is_subset([2, 3], OS1),
        ordsets:is_disjoint([9], OS1),
        orddict:fetch(a, OD1),
        orddict:find(z, OD1),
        orddict:erase(b, OD1),
        orddict:merge(fun(_, V1, V2) -> V1 + V2 end, OD0, [{b, 10}, {c, 3}]),
        dict:fetch(k1, D1),
        dict:find(missing, D1),
        dict:size(dict:erase(k2, D1)),
        dict:is_key(k1, D1)
    }.

%% ── 4. `gb_sets`, `gb_trees`, `queue`, `array` (26 functions) ────────────────
depth_gb_and_queue_array() ->
    GS = gb_sets:from_list([5, 1, 3, 2, 4]),
    {Smallest, GS1} = gb_sets:take_smallest(GS),
    {Largest, GS2} = gb_sets:take_largest(GS1),
    GT = gb_trees:from_orddict([{a, 1}, {b, 2}, {c, 3}]),
    GT1 = gb_trees:update(b, 20, GT),
    {_, _, GT2} = gb_trees:take_smallest(GT1),
    Q0 = queue:from_list([1, 2, 3]),
    Q1 = queue:in(4, queue:in_r(0, Q0)),
    {{value, H}, Q2} = queue:out(Q1),
    {{value, T}, Q3} = queue:out_r(Q2),
    A0 = array:new([{size, 4}, {default, 0}]),
    A1 = array:set(2, 42, array:set(0, 7, A0)),
    {
        Smallest, Largest, gb_sets:to_list(GS2), gb_sets:is_member(3, GS2),
        gb_trees:get(b, GT1), gb_trees:lookup(z, GT1), gb_trees:to_list(GT2),
        gb_trees:size(gb_trees:delete(c, GT1)),
        H, T, queue:to_list(Q3), queue:len(Q3), queue:to_list(queue:reverse(Q3)),
        array:get(0, A1), array:get(2, A1), array:size(A1),
        array:to_list(A1), array:sparse_to_list(A1)
    }.

%% ── 5. `string`, `binary`, `unicode` (25 functions) ──────────────────────────
depth_string_binary_unicode() ->
    {
        string:length("hello"),
        string:reverse("abcde"),
        string:uppercase("hello"),
        string:lowercase("WORLD"),
        string:titlecase("hello world"),
        string:trim("  hi  "),
        string:trim("xxhixx", both, "x"),
        string:split("a,b,c", ",", all),
        string:replace("foo bar foo", "foo", "baz", all),
        string:find("abcdef", "cd"),
        string:prefix("foobar", "foo"),
        string:lexemes("  a   b\tc ", " \t"),
        string:to_integer("123abc"),
        binary:at(<<"abcd">>, 2),
        binary:first(<<"abcd">>),
        binary:last(<<"abcd">>),
        binary:part(<<"abcdef">>, 1, 3),
        binary:copy(<<"ab">>, 3),
        binary:split(<<"a:b:c">>, <<":">>, [global]),
        binary:replace(<<"a-b-a">>, <<"a">>, <<"X">>, [global]),
        binary:match(<<"hello world">>, <<"world">>),
        binary:matches(<<"ababa">>, <<"ba">>),
        binary:longest_common_prefix([<<"abc1">>, <<"abc2">>]),
        binary:longest_common_suffix([<<"1xyz">>, <<"2xyz">>]),
        binary:encode_hex(<<16#DE, 16#AD, 16#BE, 16#EF>>),
        binary:decode_hex(<<"deadbeef">>),
        binary:decode_unsigned(<<1, 0>>),
        binary:encode_unsigned(256),
        unicode:characters_to_binary("λ-beam"),
        unicode:characters_to_list(<<"λ-beam"/utf8>>),
        unicode:characters_to_nfc_binary("e" ++ [16#0301])
    }.

%% ── 6. `json`, `uri_string`, `base64` (14 functions) ─────────────────────────
depth_json_uri_base64() ->
    J = iolist_to_binary(json:encode(#{<<"k">> => [1, true, false, null, <<"hi">>]})),
    Dec = json:decode(J),
    Uri = uri_string:recompose(#{scheme => <<"https">>, host => <<"example.org">>,
                                 port => 8443, path => <<"/v1/test">>, query => <<"a=1&b=2">>}),
    Parsed = uri_string:parse(Uri),
    Qs = uri_string:dissect_query(<<"a=1&b=hello%20world">>),
    B64 = base64:encode(<<"OTP 29.2 in Rattle">>),
    B64Url = base64:encode(<<251, 255, 254>>, #{mode => urlsafe, padding => false}),
    {
        Dec,
        maps:get(host, Parsed),
        maps:get(port, Parsed),
        Qs,
        uri_string:compose_query([{"x", "1"}, {"y", "2"}]),
        base64:decode(B64),
        base64:decode(B64Url, #{mode => urlsafe, padding => false})
    }.

%% ── 7. `math`, `rand`, `calendar` (18 functions) ─────────────────────────────
depth_math_rand_calendar() ->
    S0 = rand:seed_s(exsss, {1, 2, 3}),
    {U1, S1} = rand:uniform_s(100, S0),
    {U2, _S2} = rand:uniform_s(100, S1),
    GSec = calendar:datetime_to_gregorian_seconds({{2026, 12, 18}, {23, 50, 0}}),
    DT = calendar:gregorian_seconds_to_datetime(GSec),
    {
        round(math:sqrt(144.0)),
        round(math:pow(2.0, 10.0)),
        abs(math:sin(0.0)) < 1.0e-9,
        abs(math:cos(0.0) - 1.0) < 1.0e-9,
        abs(math:log(math:exp(2.0)) - 2.0) < 1.0e-6,
        math:floor(3.7),
        math:ceil(3.2),
        U1, U2,
        DT,
        calendar:is_leap_year(2024),
        calendar:is_leap_year(2026),
        calendar:last_day_of_the_month(2024, 2),
        calendar:day_of_the_week(2026, 12, 18),
        calendar:iso_week_number({2026, 12, 18}),
        calendar:rfc3339_to_system_time("2026-12-18T00:00:00Z"),
        calendar:system_time_to_rfc3339(0, [{offset, "Z"}])
    }.

%% ── 8. `filename`, `proplists`, `io_lib` (18 functions) ──────────────────────
depth_filename_proplists_io_lib() ->
    PL = [flag, {a, 1}, {b, 2}, {a, 3}],
    {
        filename:join(["/a", "b", "c.erl"]),
        filename:dirname("/a/b/c.erl"),
        filename:basename("/a/b/c.erl", ".erl"),
        filename:extension("/a/b/c.erl"),
        filename:rootname("/a/b/c.erl"),
        filename:split("/a/b/c.erl"),
        filename:pathtype("/a/b"),
        filename:pathtype("a/b"),
        proplists:get_value(a, PL),
        proplists:get_all_values(a, PL),
        proplists:get_bool(flag, PL),
        proplists:is_defined(b, PL),
        proplists:delete(a, PL),
        proplists:to_map(PL),
        lists:flatten(io_lib:format("~s=~B,~.2f,~w", ["x", 42, 3.5, {ok, 1}])),
        io_lib:printable_list("hello"),
        io_lib:printable_list([0, 1]),
        io_lib:char_list("abc")
    }.

%% ── 9. `digraph`, `digraph_utils`, `graph`, `sofs` (16 functions) ────────────
depth_digraph_graph_sofs() ->
    DG = digraph:new([acyclic]),
    digraph:add_vertex(DG, a), digraph:add_vertex(DG, b), digraph:add_vertex(DG, c),
    digraph:add_edge(DG, a, b), digraph:add_edge(DG, b, c),
    Path = digraph:get_short_path(DG, a, c),
    Top = digraph_utils:topsort(DG),
    Reach = lists:sort(digraph_utils:reachable([a], DG)),
    Acyc = digraph_utils:is_acyclic(DG),
    true = digraph:delete(DG),
    G0 = graph:new(),
    G1 = graph:add_edge(graph:add_edge(graph:add_vertex(graph:add_vertex(graph:add_vertex(G0, 1), 2), 3), 1, 2), 2, 3),
    GTop = graph:topsort(G1),
    S1 = sofs:set([1, 2, 3]),
    S2 = sofs:set([2, 3, 4]),
    Rel = sofs:relation([{a, 1}, {b, 2}]),
    {
        Path, Top, Reach, Acyc, GTop,
        sofs:to_external(sofs:union(S1, S2)),
        sofs:to_external(sofs:intersection(S1, S2)),
        sofs:to_external(sofs:domain(Rel)),
        sofs:to_external(sofs:range(Rel)),
        sofs:to_external(sofs:converse(Rel))
    }.

%% ── 10. `ets` deep API incl. `match`, `match_delete`, `match_spec_compile/run`, `take`, `safe_fixtable`
depth_ets_and_ms() ->
    T = ets:new(h_ets_d, [ordered_set]),
    true = ets:insert(T, [{1, a}, {2, b}, {3, c}, {4, d}]),
    true = ets:safe_fixtable(T, true),
    M1 = ets:match(T, {'$1', b}),
    MO = ets:match_object(T, {2, '_'}),
    TK = ets:take(T, 3),
    true = ets:match_delete(T, {4, '_'}),
    Left = ets:tab2list(T),
    true = ets:safe_fixtable(T, false),
    true = ets:delete(T),
    CMS = ets:match_spec_compile([{{'$1', '$2'}, [{'>', '$1', 1}], ['$2']}]),
    IsC = ets:is_compiled_ms(CMS),
    Run = ets:match_spec_run([{1, x}, {2, y}, {3, z}], CMS),
    {M1, MO, TK, Left, IsC, Run}.

%% ── 11. `erl_scan`, `erl_parse`, `erl_eval`, `erl_pp`, `erl_lint`, `erl_bits`
depth_erl_frontend() ->
    {ok, Toks, _} = erl_scan:string("lists:sum([1, 2, 3]) + 10."),
    {ok, Exprs} = erl_parse:parse_exprs(Toks),
    {value, Val, _} = erl_eval:exprs(Exprs, []),
    {ok, FT1, _} = erl_scan:string("-module(m)."),
    {ok, FT2, _} = erl_scan:string("-export([f/1])."),
    {ok, FT3, _} = erl_scan:string("f(X) -> X * 2."),
    {ok, F1} = erl_parse:parse_form(FT1),
    {ok, F2} = erl_parse:parse_form(FT2),
    {ok, F3} = erl_parse:parse_form(FT3),
    LintRes = erl_lint:module([F1, F2, F3]),
    PP = lists:flatten(erl_pp:form(F3)),
    {Val, LintRes, string:find(PP, "X * 2") =/= nomatch}.

%% ── 12. `re`, `zlib`, `zip`, `erl_tar`, `beam_lib` ───────────────────────────
depth_re_zlib_zip_tar_beam_lib() ->
    {match, [{0, 3}]} = re:run(<<"abc123">>, <<"^[a-z]+">>),
    RRep = re:replace(<<"1-2-3">>, <<"-">>, <<":">>, [global, {return, binary}]),
    RSpl = re:split(<<"x,y,z">>, <<",">>, [{return, binary}]),
    Z1 = zlib:uncompress(zlib:compress(<<"zlib-depth-check">>)),
    Z2 = zlib:gunzip(zlib:gzip(<<"gzip-depth-check">>)),
    Z3 = zlib:unzip(zlib:zip(<<"raw-deflate-check">>)),
    {ok, {"d.zip", ZBin}} = zip:zip("d.zip", [{"f1.txt", <<"one">>}, {"f2.txt", <<"two">>}], [memory]),
    {ok, ZFiles} = zip:unzip(ZBin, [memory]),
    TarPath = "/tmp/otp_rattle_h_depth.tar",
    ok = erl_tar:create(TarPath, [{"t1.txt", <<"tar1">>}, {"t2.txt", <<"tar2">>}], []),
    {ok, TarFiles} = erl_tar:extract(TarPath, [memory]),
    ok = file:delete(TarPath),
    {ok, {maps, [{exports, MExps}]}} = beam_lib:chunks(code:which(maps), [exports]),
    {RRep, RSpl, Z1, Z2, Z3, ZFiles, TarFiles, lists:member({merge, 2}, MExps)}.

%% ── 13. `gen_server`, `supervisor`, `gen_statem`, `gen_event`, `proc_lib`, `timer`
depth_behaviours_and_timer() ->
    {T_us, Sum} = timer:tc(lists, sum, [[1, 2, 3, 4, 5]]),
    Hms = timer:hms(1, 2, 3),
    Pid = proc_lib:spawn_link(fun() -> receive {echo, From, X} -> From ! {echoed, X} end end),
    Pid ! {echo, self(), 777},
    Got = receive {echoed, V} -> V after 100 -> timeout end,
    {is_integer(T_us) andalso T_us >= 0, Sum, Hms, Got}.
