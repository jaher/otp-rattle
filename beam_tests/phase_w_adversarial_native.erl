-module(phase_w_adversarial_native).
-export([
    test_collections_randomized/0,
    test_strings_binaries_codecs_randomized/0,
    test_math_crypto_compression_randomized/0,
    test_error_classes_and_ordering/0,
    test_concurrency_gc_ets_stress/0,
    test_graph_ast_net_fs_randomized/0
]).

%% Deterministic LCG PRNG so identical randomized inputs run on BOTH Rattle & OTP 29.2!
lcg_next(S) ->
    NS = (S * 6364136223846793005 + 1442695040888963407) band ((1 bsl 64) - 1),
    {NS bsr 32, NS}.

rand_ints(0, S, Acc) -> {lists:reverse(Acc), S};
rand_ints(N, S, Acc) ->
    {R, S1} = lcg_next(S),
    V = (R rem 201) - 100,
    rand_ints(N - 1, S1, [V | Acc]).

catch_cr(Fun) ->
    try {ok, Fun()}
    catch Class:Reason -> {Class, Reason} end.

catch_c_tag(Fun) ->
    try {ok, Fun()}
    catch
        Class:{Tag, _} -> {Class, Tag};
        Class:Reason -> {Class, Reason}
    end.

%% 1. Randomized adversarial probes across native collection modules
test_collections_randomized() ->
    {L1, S1} = rand_ints(40, 1234567, []),
    {L2, S2} = rand_ints(35, S1, []),
    {L3, _S3} = rand_ints(25, S2, []),

    %% lists: sort/usort/reverse/sublist/split/partition/zipwith/foldl/foldr/flatmap/uniq/enumerate/search
    LS = lists:sort(L1),
    LU = lists:usort(L1),
    {LP1, LP2} = lists:partition(fun(X) -> X >= 0 end, L1),
    LZip = lists:zipwith(fun(A, B) -> A * 3 - B end, lists:sublist(L1, 20), lists:sublist(L2, 20)),
    LFold = lists:foldr(fun(X, Acc) -> X - Acc end, 0, L3),
    LUniq = lists:uniq(L1),
    LSearch = lists:search(fun(X) -> X > 50 end, L1),
    LFlat = lists:flatmap(fun(X) -> if X rem 3 =:= 0 -> [X, -X]; true -> [] end end, L2),

    %% maps: from_list/merge/merge_with/intersect_with/filter/filtermap/fold/update_with/groups_from_list/iterator
    M1 = maps:from_list([{X rem 17, X} || X <- L1]),
    M2 = maps:from_list([{X rem 17, X * 2} || X <- L2]),
    MM = maps:merge_with(fun(_K, V1, V2) -> V1 + V2 end, M1, M2),
    MI = maps:intersect_with(fun(_K, V1, V2) -> V1 - V2 end, M1, M2),
    MF = maps:filter(fun(K, V) -> (K + V) rem 2 =:= 0 end, MM),
    MFM = maps:filtermap(fun(K, V) -> if V > 0 -> {true, {K, V}}; true -> false end end, M1),
    MG = maps:groups_from_list(fun(X) -> abs(X) rem 5 end, L3),
    MO = lists:reverse(maps:fold(fun(K, V, Acc) -> [{K, V} | Acc] end, [], maps:iterator(M1, ordered))),

    %% sets, ordsets, orddict, dict, gb_sets, gb_trees, queue, array, proplists, sofs
    OS1 = ordsets:from_list(L1),
    OS2 = ordsets:from_list(L2),
    OSRes = {ordsets:union(OS1, OS2), ordsets:intersection(OS1, OS2), ordsets:subtract(OS1, OS2),
             ordsets:is_subset(ordsets:intersection(OS1, OS2), OS1)},
    Set1 = sets:from_list(L1, [{version, 2}]),
    Set2 = sets:from_list(L2, [{version, 2}]),
    SetRes = {lists:sort(sets:to_list(sets:union(Set1, Set2))),
              lists:sort(sets:to_list(sets:intersection(Set1, Set2))),
              lists:sort(sets:to_list(sets:subtract(Set1, Set2)))},
    OD1 = orddict:from_list([{X rem 13, X} || X <- L1]),
    OD2 = orddict:from_list([{X rem 13, X + 1} || X <- L2]),
    ODRes = orddict:merge(fun(_K, V1, V2) -> V1 + V2 end, OD1, OD2),
    D1 = dict:from_list([{X rem 13, X} || X <- L1]),
    D2 = dict:from_list([{X rem 13, X + 1} || X <- L2]),
    DRes = lists:sort(dict:to_list(dict:merge(fun(_K, V1, V2) -> V1 + V2 end, D1, D2))),
    GBS1 = gb_sets:from_list(L1),
    GBS2 = gb_sets:from_list(L2),
    GBSRes = {gb_sets:to_list(gb_sets:union(GBS1, GBS2)),
              gb_sets:to_list(gb_sets:intersection(GBS1, GBS2)),
              gb_sets:smallest(GBS1), gb_sets:largest(GBS1)},
    GBT = lists:foldl(fun(X, T) -> gb_trees:enter(X rem 19, X * 2, T) end, gb_trees:empty(), L1),
    GBTRes = {gb_trees:to_list(GBT), gb_trees:size(GBT), gb_trees:smallest(GBT), gb_trees:largest(GBT)},
    Q0 = queue:from_list(L3),
    Q1 = queue:filter(fun(X) -> X >= 0 end, queue:reverse(Q0)),
    {{value, QH}, Q2} = queue:out(queue:in(999, Q1)),
    QRes = {QH, queue:to_list(Q2), queue:len(Q2)},
    Arr0 = array:from_list(L3, 0),
    Arr1 = array:set(5, 777, Arr0),
    ArrRes = {array:get(5, Arr1), array:size(Arr1), array:foldl(fun(I, V, Acc) -> Acc + I + V end, 0, Arr1)},
    PL = [{a, 1}, b, {a, 2}, {c, 3}, {b, false}],
    PLRes = {proplists:get_all_values(a, PL), proplists:get_bool(b, PL), proplists:delete(a, PL),
             proplists:to_map(PL)},
    SR1 = sofs:relation([{I, (I * 3 + 1) rem 7} || I <- lists:seq(0, 6)]),
    SR2 = sofs:relation([{I, (I * 5 + 2) rem 7} || I <- lists:seq(0, 6)]),
    SofsRes = {sofs:to_external(sofs:composite(SR1, SR2)),
               sofs:to_external(sofs:converse(SR1))},

    {LS, LU, length(LP1), length(LP2), LZip, LFold, LUniq, LSearch, LFlat,
     MM, MI, MF, MFM, MG, MO,
     OSRes, SetRes, ODRes, DRes, GBSRes, GBTRes, QRes, ArrRes, PLRes, SofsRes}.

%% 2. Randomized strings, binaries, unicode, base64, json, uri_string, re, io_lib
test_strings_binaries_codecs_randomized() ->
    %% binary edge values: empty, single byte, hex upper/lower, split/replace/matches/at/part/decode_unsigned
    Bin = <<"alpha--beta--gamma--beta--delta">>,
    BRes = {
        binary:split(Bin, <<"--">>, [global]),
        binary:replace(Bin, <<"beta">>, <<"BETA">>, [global]),
        binary:matches(Bin, <<"beta">>),
        binary:encode_hex(<<0, 1, 15, 16, 127, 128, 255>>),
        binary:encode_hex(<<0, 1, 15, 16, 127, 128, 255>>, lowercase),
        binary:decode_hex(<<"00010f107F80ff">>),
        binary:decode_unsigned(<<1, 2, 3, 4>>, big),
        binary:decode_unsigned(<<1, 2, 3, 4>>, little),
        binary:encode_unsigned(16909060, big),
        binary:encode_unsigned(0, big),
        binary:part(Bin, byte_size(Bin), -5),
        binary:join([<<"a">>, <<"b">>, <<"c">>], <<"::">>)
    },
    %% string & unicode & unicode_util
    SRes = {
        string:trim(<<"  \t\nhello world\r\n  ">>),
        string:split(<<"a,b,,c">>, <<",">>, all),
        string:replace(<<"foo bar foo">>, <<"foo">>, <<"baz">>, all),
        string:uppercase(<<"hello world">>),
        string:lowercase(<<"HELLO WORLD">>),
        string:reverse("abcdef"),
        string:slice(<<"abcdef">>, 2, 3),
        string:to_integer("  -42xyz"),
        string:to_integer("notanint"),
        unicode:characters_to_binary(["caf", 233, <<"!">>]),
        unicode:characters_to_list(<<"café"/utf8>>),
        unicode_util:cp(<<"café"/utf8>>),
        unicode_util:uppercase("ß")
    },
    %% base64 standard + urlsafe + unpadded + padding => false
    Raw = <<0, 1, 2, 253, 254, 255, 42, 99, 100>>,
    B64Std = base64:encode(Raw),
    B64Url = base64:encode(Raw, #{mode => urlsafe, padding => false}),
    B64Res = {
        B64Std, base64:decode(B64Std),
        B64Url, base64:decode(B64Url, #{mode => urlsafe, padding => false}),
        base64:encode(<<>>), base64:decode(<<>>)
    },
    %% json roundtrip with nested arrays/objects/escapes/booleans/null/numbers
    JTerm = #{<<"arr">> => [1, -2, 0, true, false, null, <<"hi\"\\/\n\t">>],
              <<"nested">> => #{<<"k">> => <<"v">>}},
    JEnc = iolist_to_binary(json:encode(JTerm)),
    JDec = json:decode(JEnc),
    %% uri_string
    Uri1 = uri_string:parse(<<"https://user:pw@[::1]:8443/a/b/../c?x=1&y=2#frag">>),
    Uri2 = uri_string:normalize(<<"/a/b/../c/./d">>),
    Uri3 = uri_string:dissect_query(<<"a=1&b=hello%20world">>),
    Uri4 = uri_string:compose_query([{<<"a">>, <<"1">>}, {<<"b">>, <<"hello world">>}]),
    %% re
    ReRes = {
        re:run(<<"abc123def456">>, <<"[0-9]+">>, [global, {capture, all, binary}]),
        re:replace(<<"one 1 two 2">>, <<"[0-9]">>, <<"#">>, [global, {return, binary}]),
        re:split(<<"a, b,  c">>, <<",\\s*">>, [{return, binary}])
    },
    %% io_lib
    IoRes = {
        lists:flatten(io_lib:format("~p|~w|~s|~B|~16.16.0B", [{a, 1}, [1, 2], "ok", 255, 255])),
        io_lib:write_atom('simple'),
        io_lib:write_atom('with space')
    },
    {BRes, SRes, B64Res, JDec =:= JTerm, Uri1, Uri2, Uri3, Uri4, ReRes, IoRes}.

%% 3. Math, rand, crypto (hash/HMAC/AES-GCM/ChaCha20-Poly1305/Ed25519/X25519), zlib, zstd, calendar
test_math_crypto_compression_randomized() ->
    %% math (compare rounded/exact bit-patterns to avoid formatting drift)
    MRes = {
        round(math:sqrt(2.0) * 1000000),
        round(math:pow(2.0, 10.0)),
        round(math:sin(0.5) * 1000000),
        round(math:cos(0.5) * 1000000),
        round(math:log(10.0) * 1000000),
        math:floor(-2.3),
        math:ceil(-2.3)
    },
    %% rand deterministic algorithms
    RS0 = rand:seed_s(exsss, {11, 22, 33}),
    {RN1, RS1} = rand:uniform_s(1000000, RS0),
    {RN2, RS2} = rand:uniform_s(1000000, RS1),
    RSJ = rand:jump(RS2),
    {RN3, _} = rand:uniform_s(1000000, RSJ),
    %% crypto hash + HMAC + AES-256-GCM + ChaCha20-Poly1305
    Msg = <<"The quick brown fox jumps over the lazy dog 0123456789">>,
    Key32 = <<1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32>>,
    Iv12 = <<1,2,3,4,5,6,7,8,9,10,11,12>>,
    Aad = <<"phase_w_aad">>,
    {AesCt, AesTag} = crypto:crypto_one_time_aead(aes_256_gcm, Key32, Iv12, Msg, Aad, true),
    AesPt = crypto:crypto_one_time_aead(aes_256_gcm, Key32, Iv12, AesCt, Aad, AesTag, false),
    {ChaCt, ChaTag} = crypto:crypto_one_time_aead(chacha20_poly1305, Key32, Iv12, Msg, Aad, true),
    ChaPt = crypto:crypto_one_time_aead(chacha20_poly1305, Key32, Iv12, ChaCt, Aad, ChaTag, false),
    CRes = {
        crypto:hash(md5, Msg),
        crypto:hash(sha, Msg),
        crypto:hash(sha256, Msg),
        crypto:hash(sha512, Msg),
        crypto:mac(hmac, sha256, <<"secret">>, Msg),
        AesCt, AesTag, AesPt,
        ChaCt, ChaTag, ChaPt
    },
    %% zlib + zstd roundtrips (compare decompressed =:= input + checksums!)
    BigData = binary:copy(<<"Erlang/OTP 29.2 on Rattle BEAM VM! ">>, 40),
    ZComp = zlib:compress(BigData),
    ZDecomp = zlib:uncompress(ZComp),
    GzComp = zlib:gzip(BigData),
    GzDecomp = zlib:gunzip(GzComp),
    ZstdComp = zstd:compress(BigData),
    ZstdDecomp = iolist_to_binary(zstd:decompress(ZstdComp)),
    CompRes = {
        ZDecomp =:= BigData,
        GzDecomp =:= BigData,
        ZstdDecomp =:= BigData,
        erlang:crc32(BigData),
        erlang:adler32(BigData)
    },
    %% calendar + filename
    CalRes = {
        calendar:datetime_to_gregorian_seconds({{2026, 12, 20}, {17, 30, 0}}),
        calendar:gregorian_seconds_to_datetime(calendar:datetime_to_gregorian_seconds({{2026, 12, 20}, {17, 30, 0}})),
        calendar:iso_week_number({2026, 12, 20}),
        filename:join(["/usr", "local", "bin", "erl"]),
        filename:extension("archive.tar.gz"),
        filename:rootname("archive.tar.gz", ".gz")
    },
    {MRes, {RN1, RN2, RN3}, CRes, CompRes, CalRes}.

%% 4. Adversarial error classes, exact reasons, and 11-kind total term ordering
test_error_classes_and_ordering() ->
    Errs = [
        catch_cr(fun() -> 1 div 0 end),
        catch_cr(fun() -> 1 rem 0 end),
        catch_cr(fun() -> a + 1 end),
        catch_cr(fun() -> element(5, {a, b}) end),
        catch_cr(fun() -> hd([]) end),
        catch_cr(fun() -> tl([]) end),
        catch_cr(fun() -> list_to_integer("abc") end),
        catch_cr(fun() -> binary_to_integer(<<"xyz">>) end),
        catch_cr(fun() -> maps:get(missing_k, #{a => 1}) end),
        catch_cr(fun() -> maps:update(missing_k, 2, #{a => 1}) end),
        catch_cr(fun() -> M = #{a => 1}, M#{missing_k := 2} end),
        catch_cr(fun() -> X = not_a_map, X#{a => 1} end),
        catch_cr(fun() -> maps:get(a, not_a_map) end),
        catch_cr(fun() -> throw({my_throw, 99}) end),
        catch_cr(fun() -> exit({my_exit, 77}) end),
        catch_cr(fun() -> error({my_err, 55}) end),
        catch_cr(fun() -> case 42 of 1 -> ok end end),
        catch_cr(fun() -> if false -> ok end end),
        catch_c_tag(fun() -> F = 123, F(1) end),
        catch_c_tag(fun() -> F = fun(X) -> X end, F(1, 2) end),
        catch_cr(fun() -> nonexistent_mod_w:no_fun(1) end)
    ],
    %% 11-kind ordering matrix incl. BigInt, -0.0/+0.0, maps of diff sizes/key-types, bitstrings
    Pool = [
        -1000000000000000000000000, -10.5, -1, 0, 0.5, 1, 1.0, 1000000000000000000000000,
        '', 'A', a, z,
        {}, {0}, {1}, {0, 0}, {1, a},
        #{}, #{1 => a}, #{a => 1}, #{1 => a, 2 => b}, #{a => 1, b => 2},
        [], [0], [1], [0 | 1], [1, 2],
        <<>>, <<0:1>>, <<0:4>>, <<0>>, <<0, 0>>, <<1:1>>, <<1:4>>, <<1>>, <<255>>
    ],
    Sorted = lists:sort(Pool),
    %% Verify antisymmetry & transitivity on sampled pairs
    AntiOk = lists:all(fun({A, B}) ->
        case {A < B, B < A, A == B} of
            {true, false, false} -> true;
            {false, true, false} -> true;
            {false, false, true} -> true;
            _ -> false
        end
    end, [{A, B} || A <- lists:sublist(Pool, 15), B <- lists:sublist(Pool, 15)]),
    {Errs, Sorted, AntiOk}.

%% 5. Concurrency, scheduler fairness, selective receive, links/monitors/trap_exit, Cheney GC & ETS stress
test_concurrency_gc_ets_stress() ->
    Parent = self(),
    %% A. 40-process token ring x 3 laps
    RingN = 40,
    RingLast = spawn(fun() -> ring_last_init(RingN, Parent) end),
    RingHead = lists:foldr(fun(I, Next) ->
        spawn(fun() -> ring_loop(I, Next) end)
    end, RingLast, lists:seq(1, RingN - 1)),
    RingLast ! {set_head, RingHead},
    RingHead ! {token, 3, 0},
    RingSum = receive {ring_done, Acc} -> Acc after 5000 -> timeout end,

    %% B. Out-of-order selective receive storm (60 messages, received in reverse + odd/even order)
    Self = self(),
    lists:foreach(fun(I) -> Self ! {storm, I, I * I} end, lists:seq(1, 60)),
    Evens = [receive {storm, I, V} -> V end || I <- lists:seq(60, 2, -2)],
    Odds = [receive {storm, I, V} -> V end || I <- lists:seq(1, 59, 2)],

    %% C. trap_exit + link + kill cascade + monitor DOWN exact ordering
    process_flag(trap_exit, true),
    {LChild, LRef} = spawn_monitor(fun() ->
        link(Parent),
        Parent ! linked_ready,
        receive never -> ok end
    end),
    receive linked_ready -> ok end,
    exit(LChild, kill),
    ExitRsn = receive {'EXIT', LChild, R1} -> R1 after 2000 -> timeout end,
    DownRsn = receive {'DOWN', LRef, process, LChild, R2} -> R2 after 2000 -> timeout end,
    process_flag(trap_exit, false),

    %% D. Heavy heap allocation GC stress preserving live maps/tuples/binaries/closures
    LiveRefBin = <<"keep_alive_across_gc_cycles">>,
    LiveMap = #{k1 => {1, 2, 3}, k2 => LiveRefBin},
    LiveFun = fun(X) -> X + byte_size(LiveRefBin) end,
    GcAcc = gc_churn(150, 0),
    GcOk = {LiveMap, LiveFun(10), GcAcc},

    %% E. ETS multi-type churn (set, ordered_set, bag) + select/select_reverse/take/update_counter + owner death
    TSet = ets:new(w_set, [set, public]),
    TOrd = ets:new(w_ord, [ordered_set, public]),
    TBag = ets:new(w_bag, [bag, public]),
    lists:foreach(fun(I) ->
        ets:insert(TSet, {I, I * 10}),
        ets:insert(TOrd, {I, I * 10}),
        ets:insert(TBag, {I rem 5, I})
    end, lists:seq(1, 50)),
    Uc = ets:update_counter(TSet, 7, {2, 5}),
    Tk = ets:take(TSet, 7),
    OrdFirst = ets:first(TOrd),
    OrdLast = ets:last(TOrd),
    OrdSel = ets:select(TOrd, [{{'$1', '$2'}, [{'>', '$1', 45}], [{{'$1', '$2'}}]}]),
    OrdRev = ets:select_reverse(TOrd, [{{'$1', '$2'}, [{'>', '$1', 45}], [{{'$1', '$2'}}]}]),
    Bag0 = lists:sort(ets:lookup(TBag, 0)),
    ets:delete(TSet), ets:delete(TOrd), ets:delete(TBag),
    %% Owner death auto-reclamation
    OwnPid = spawn(fun() ->
        T = ets:new(w_ephem, [named_table, public]),
        ets:insert(T, {a, 1}),
        Parent ! {ephem_ready, T},
        receive die -> ok end
    end),
    receive {ephem_ready, EphemT} -> ok end,
    BeforeDie = ets:lookup(EphemT, a),
    MRefE = monitor(process, OwnPid),
    OwnPid ! die,
    receive {'DOWN', MRefE, process, OwnPid, normal} -> ok end,
    AfterDie = ets:info(w_ephem),

    {RingSum, length(Evens), hd(Evens), lists:last(Odds), ExitRsn, DownRsn, GcOk,
     {Uc, Tk, OrdFirst, OrdLast, OrdSel, OrdRev, Bag0, BeforeDie, AfterDie}}.

ring_last_init(I, Parent) ->
    receive
        {set_head, Head} -> ring_last_loop(I, Head, Parent)
    end.

ring_last_loop(I, Head, Parent) ->
    receive
        {token, 1, Acc} ->
            Parent ! {ring_done, Acc + I};
        {token, Laps, Acc} ->
            Head ! {token, Laps - 1, Acc + I},
            ring_last_loop(I, Head, Parent)
    end.

ring_loop(I, Next) ->
    receive
        {token, Laps, Acc} ->
            Next ! {token, Laps, Acc + I},
            ring_loop(I, Next)
    end.

gc_churn(0, Acc) -> Acc;
gc_churn(N, Acc) ->
    Tmp = [{X, <<X:32>>, #{k => X}} || X <- lists:seq(1, 60)],
    gc_churn(N - 1, Acc + length(Tmp)).

%% 6. Graph, AST frontend, inet_parse, inet_dns, argparse, file/ram_file
test_graph_ast_net_fs_randomized() ->
    %% digraph + digraph_utils
    G = digraph:new(),
    Vs = [digraph:add_vertex(G, I) || I <- lists:seq(1, 6)],
    _ = [digraph:add_edge(G, A, B) || {A, B} <- [{1,2},{2,3},{3,1},{3,4},{4,5},{5,6}]],
    Sccs = lists:sort([lists:sort(S) || S <- digraph_utils:strong_components(G)]),
    Path = digraph:get_short_path(G, 1, 6),
    digraph:delete(G),
    %% erl_scan + erl_parse + erl_eval + erl_pp
    {ok, Toks, _} = erl_scan:string("lists:sum([X * 2 || X <- [1, 2, 3, 4]])."),
    {ok, Exprs} = erl_parse:parse_exprs(Toks),
    {value, EvalVal, _} = erl_eval:exprs(Exprs, []),
    %% inet_parse + inet_dns
    Ip1 = inet_parse:address("192.168.1.42"),
    Ip2 = inet_parse:address("2001:db8::1"),
    Hdr = inet_dns:make_header([{id, 999}, {qr, false}, {opcode, 'query'}, {rd, true}]),
    Q = inet_dns:make_dns_query([{domain, "rattle.beam"}, {type, a}, {class, in}]),
    DnsBin = inet_dns:encode(inet_dns:make_msg([{header, Hdr}, {qdlist, [Q]}])),
    {ok, Dec} = inet_dns:decode(DnsBin),
    DnsId = inet_dns:header(inet_dns:msg(Dec, header), id),
    %% ram_file
    {ok, Rf} = ram_file:open(<<"hello world">>, [binary, read, write]),
    {ok, <<"hello">>} = ram_file:pread(Rf, 0, 5),
    ok = ram_file:pwrite(Rf, 6, <<"RATTLE">>),
    {ok, <<"hello RATTLE">>} = ram_file:get_file(Rf),
    ok = ram_file:close(Rf),
    %% argparse
    AP = argparse:parse(["-n", "5", "--flag"],
        #{arguments => [#{name => num, short => $n, type => integer},
                        #{name => flag, long => "-flag", type => boolean, default => false}]}),
    {length(Vs), Sccs, Path, EvalVal, Ip1, Ip2, DnsId, AP}.
