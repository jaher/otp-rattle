-module(phase_j_wave3g_native).
-export([
    test_ets/0,
    test_re/0,
    test_zstd/0,
    test_argparse/0,
    test_file_sorter/0,
    test_pool/0
]).

test_ets() ->
    T = ets:new(w3g_ets_tab, [ordered_set, named_table]),
    true = ets:insert(T, [{a, 1}, {b, 2}, {c, 3}]),
    false = ets:insert_new(T, {a, 99}),
    true = ets:insert_new(T, {d, 4}),
    FL = ets:foldl(fun({K, V}, Acc) -> [{K, V} | Acc] end, [], T),
    FR = ets:foldr(fun({K, V}, Acc) -> [{K, V} | Acc] end, [], T),
    TestMsOk = ets:test_ms({a, 1}, [{{'$1', '$2'}, [{'>', '$2', 0}], ['$1']}]),
    TestMsNo = ets:test_ms({a, 0}, [{{'$1', '$2'}, [{'>', '$2', 0}], ['$1']}]),
    RepN = ets:select_replace(T, [{{a, 1}, [], [{{a, 10}}]}]),
    Slot0 = ets:slot(T, 0),
    {M1, C1} = ets:match(T, {'$1', '$2'}, 2),
    {M2, C2} = ets:match(C1),
    M3 = ets:match(C2),
    {MO1, OC1} = ets:match_object(T, {'_', '_'}, 2),
    {MO2, OC2} = ets:match_object(OC1),
    MO3 = ets:match_object(OC2),
    true = ets:setopts(T, [{heir, none}]),
    %% tab2file / tabfile_info / file2tab
    Fname = "/tmp/w3g_native_ets.tab",
    ok = ets:tab2file(T, Fname),
    true = ets:delete(T),
    {ok, FInfo} = ets:tabfile_info(Fname),
    {ok, T2} = ets:file2tab(Fname),
    Reopened = ets:tab2list(T2),
    %% rename + init_table + give_away
    w3g_ets_renamed = ets:rename(T2, w3g_ets_renamed),
    true = ets:init_table(w3g_ets_renamed, fun(read) -> {[{x, 100}, {y, 200}], fun(read) -> end_of_input end} end),
    AfterInit = ets:tab2list(w3g_ets_renamed),
    Parent = self(),
    Child = spawn(fun() ->
        receive
            {'ETS-TRANSFER', w3g_ets_renamed, Parent, gift_ok} ->
                L = ets:tab2list(w3g_ets_renamed),
                ets:delete(w3g_ets_renamed),
                Parent ! {xfer_done, L}
        after 500 ->
            Parent ! xfer_timeout
        end
    end),
    true = ets:give_away(w3g_ets_renamed, Child, gift_ok),
    XferRes = receive X -> X after 500 -> timeout end,
    _ = file:delete(Fname),
    {
        FL, FR, TestMsOk, TestMsNo, RepN, Slot0,
        {M1, M2, M3}, {MO1, MO2, MO3},
        {proplists:get_value(name, FInfo), proplists:get_value(type, FInfo),
         proplists:get_value(size, FInfo), proplists:get_value(version, FInfo)},
        Reopened, AfterInit, XferRes,
        length(ets:module_info(exports))
    }.

test_re() ->
    {ok, MP} = re:compile("(?<key>[a-z]+)=(?<val>[0-9]+)"),
    Insp = re:inspect(MP, namelist),
    Run1 = re:run("foo=123", MP, [{capture, all, list}]),
    {ok, UMP} = re:ucompile(<<"abc">>, []),
    URun = re:urun(<<"hello abc">>, UMP, []),
    %% Lookahead, lookbehind, and atomic groups
    LA = {re:run("foobar", "foo(?=bar)", [{capture, all, list}]),
          re:run("foobaz", "foo(?!bar)", [{capture, all, list}]),
          re:run("foobar", "foo(?!bar)")},
    LB = {re:run("foobar", "(?<=foo)bar", [{capture, all, list}]),
          re:run("bazbar", "(?<!foo)bar", [{capture, all, list}]),
          re:run("foobar", "(?<!foo)bar")},
    Atom = {re:run("aaab", "(?>a+)b"),
            re:run("aaa", "(?>a+)a")},
    Repl = re:replace("a1 b2 c3", "([a-z])([0-9])", "\\2:\\1", [global, {return, list}]),
    Spl = re:split("x,y,,z", ",", [{return, list}]),
    VerOk = is_binary(re:version()) andalso byte_size(re:version()) > 0,
    {
        Insp, Run1, URun, LA, LB, Atom, Repl, Spl, VerOk,
        length(re:module_info(exports))
    }.

test_zstd() ->
    %% Repetitive text to verify real LZ77/FSE compressed-block compression (< 50% size)
    Chunk = <<"The quick brown fox jumps over the lazy dog! 0123456789 ">>,
    Big = iolist_to_binary(lists:duplicate(12, Chunk)),
    Comp = iolist_to_binary(zstd:compress(Big)),
    Decomp = iolist_to_binary(zstd:decompress(Comp)),
    CompressedWell = byte_size(Comp) < (byte_size(Big) div 2),
    {ok, Hdr} = zstd:get_frame_header(Comp),
    HdrFcs = maps:get(frameContentSize, Hdr),
    %% Streaming context API
    {ok, CCtx} = zstd:context(compress),
    ok = zstd:set_parameter(CCtx, compressionLevel, 3),
    Lvl = zstd:get_parameter(CCtx, compressionLevel),
    {continue, C1} = zstd:stream(CCtx, <<"hello ">>),
    {continue, C2} = zstd:flush(CCtx),
    {done, SComp} = zstd:finish(CCtx, <<"zstd stream!">>),
    ok = zstd:reset(CCtx),
    ok = zstd:close(CCtx),
    SDecomp = iolist_to_binary(zstd:decompress([C1, C2, SComp])),
    %% Dictionary API (raw dict has id 0)
    {ok, CDict} = zstd:dict(compress, <<"raw dictionary bytes">>),
    {ok, DDict} = zstd:dict(decompress, <<"raw dictionary bytes">>, #{}),
    DictId0 = {zstd:get_dict_id(CDict), zstd:get_dict_id(DDict), zstd:get_dict_id(Comp)},
    {
        Decomp =:= Big, CompressedWell, HdrFcs =:= byte_size(Big),
        Lvl, SDecomp, DictId0,
        length(zstd:module_info(exports))
    }.

test_argparse() ->
    Cmd = #{
        arguments => [
            #{name => verbose, short => $v, type => boolean, action => count, default => 0},
            #{name => port, short => $p, long => "-port", type => integer, default => 8080},
            #{name => host, type => string, default => "localhost"}
        ],
        handler => fun(#{port := P, host := H, verbose := V}) -> {handled, H, P, V} end
    },
    Val1 = argparse:validate(Cmd),
    Val2 = argparse:validate(Cmd, #{progname => "demo"}),
    {ok, M1, P1, _} = argparse:parse(["-vv", "--port=9090", "example.com"], Cmd),
    {ok, M2, P2, _} = argparse:parse(["-p", "443"], Cmd, #{progname => "demo"}),
    Err1 = case argparse:parse(["--port", "abc"], Cmd) of
        {error, {["erl"], _, "abc", _}} -> bad_int_err;
        Other -> Other
    end,
    RunRes = argparse:run(["-v", "-p", "3000", "api.local"], Cmd, #{progname => "demo"}),
    HelpBin = unicode:characters_to_binary(argparse:help(Cmd, #{progname => "demo"})),
    HelpHasProg = binary:match(HelpBin, <<"demo">>) =/= nomatch,
    FmtErr = lists:flatten(argparse:format_error({["demo"], undefined, "--bad", <<"unknown argument">>})),
    FmtErrOk = string:find(FmtErr, "demo") =/= nomatch andalso string:find(FmtErr, "--bad") =/= nomatch,
    {
        Val1, Val2, M1, P1, M2, P2, Err1, RunRes, HelpHasProg, FmtErrOk,
        length(argparse:module_info(exports))
    }.

test_file_sorter() ->
    F1 = "/tmp/w3g_fs_n1.bin",
    F2 = "/tmp/w3g_fs_n2.bin",
    FOut = "/tmp/w3g_fs_nout.bin",
    WriteTerms = fun(File, Terms) ->
        Bin = iolist_to_binary([
            begin B = term_to_binary(T), <<(byte_size(B)):32/big, B/binary>> end
            || T <- Terms
        ]),
        ok = file:write_file(File, Bin)
    end,
    ReadTerms = fun Read(<<Sz:32/big, B:Sz/binary, Rest/binary>>) ->
            [binary_to_term(B) | Read(Rest)];
        Read(<<>>) -> []
    end,
    WriteTerms(F1, [{b, 2}, {a, 1}, {c, 3}, {a, 1}]),
    WriteTerms(F2, [{d, 4}, {a, 0}]),
    %% Unsorted check catches out-of-order element
    {ok, UnsortedBad} = file_sorter:check([F1]),
    %% sort/2 + check/1
    ok = file_sorter:sort([F1], FOut),
    {ok, B1} = file:read_file(FOut),
    Chk1 = file_sorter:check([FOut]),
    %% sort/3 unique + descending
    ok = file_sorter:sort([F1], FOut, [{order, descending}, {unique, true}]),
    {ok, B2} = file:read_file(FOut),
    %% keysort/4 + keymerge/3 + keycheck/2
    ok = file_sorter:keysort(2, [F1], FOut, [{order, descending}]),
    {ok, B3} = file:read_file(FOut),
    ok = file_sorter:keysort(1, F1),
    ok = file_sorter:keysort(1, F2),
    ok = file_sorter:keymerge(1, [F1, F2], FOut),
    {ok, B4} = file:read_file(FOut),
    KChk = file_sorter:keycheck(1, [FOut]),
    %% merge/2
    ok = file_sorter:sort(F1),
    ok = file_sorter:sort(F2),
    ok = file_sorter:merge([F1, F2], FOut),
    {ok, B5} = file:read_file(FOut),
    lists:foreach(fun file:delete/1, [F1, F2, FOut]),
    {
        length(UnsortedBad) =:= 1,
        ReadTerms(B1), Chk1,
        ReadTerms(B2), ReadTerms(B3), ReadTerms(B4), KChk, ReadTerms(B5),
        length(file_sorter:module_info(exports))
    }.

test_pool() ->
    {ok, St0} = pool:init([]),
    {reply, N1, St1} = pool:handle_call(get_node, from, St0),
    {reply, Nodes1, _} = pool:handle_call(get_nodes, from, St1),
    {noreply, St2} = pool:handle_cast(ignored, St1),
    {noreply, St3} = pool:handle_info({'worker@host', load, 0}, St2),
    {reply, N2, St4} = pool:handle_call(get_node, from, St3),
    {noreply, St5} = pool:handle_info({nodedown, 'worker@host'}, St4),
    {stop, normal, stopped, St6} = pool:handle_call(stop, from, St5),
    TermOk = pool:terminate(normal, St6),
    DoSp = pool:do_spawn(group_leader(), lists, reverse, [[1, 2, 3]]),
    {
        N1 =:= node(), Nodes1, N2, St5, TermOk, DoSp,
        length(pool:module_info(exports))
    }.
