-module(phase_j_wave3h_native).
-export([
    test_sofs/0,
    test_beam_lib/0,
    test_zip/0,
    test_erl_tar/0,
    test_man_docs/0
]).

test_sofs() ->
    E = sofs:empty_set(),
    IsE = sofs:is_empty_set(E),
    S1 = sofs:set([c, a, b, a]),
    S2 = sofs:set([b, c, d]),
    U = sofs:to_external(sofs:union(S1, S2)),
    I = sofs:to_external(sofs:intersection(S1, S2)),
    D = sofs:to_external(sofs:difference(S1, S2)),
    SD = sofs:to_external(sofs:symdiff(S1, S2)),
    SP = begin
        {P1, P2, P3} = sofs:symmetric_partition(S1, S2),
        {sofs:to_external(P1), sofs:to_external(P2), sofs:to_external(P3)}
    end,
    Sub = {sofs:is_subset(sofs:set([a, b]), S1), sofs:is_subset(S1, S2), sofs:is_disjoint(sofs:set([x]), S1)},
    %% Relations & functions
    R1 = sofs:relation([{a, 1}, {a, 2}, {b, 2}, {c, 3}], [{atom, integer}]),
    Dom = sofs:to_external(sofs:domain(R1)),
    Rng = sofs:to_external(sofs:range(R1)),
    Conv = sofs:to_external(sofs:converse(R1)),
    Img = sofs:to_external(sofs:image(R1, sofs:set([a, c]))),
    InvImg = sofs:to_external(sofs:inverse_image(R1, sofs:set([2], [integer]))),
    Res = sofs:to_external(sofs:restriction(R1, sofs:set([a]))),
    DRes = sofs:to_external(sofs:drestriction(R1, sofs:set([a]))),
    F1 = sofs:a_function([{a, 10}, {b, 20}], [{atom, integer}]),
    F2 = sofs:a_function([{10, x}, {20, y}], [{integer, atom}]),
    Comp = sofs:to_external(sofs:composite(F1, F2)),
    InvF = sofs:to_external(sofs:inverse(F1)),
    ExtF = sofs:to_external(sofs:extension(F1, sofs:set([a, b, c]), sofs:from_term(0, integer))),
    %% Family ops
    Fam = sofs:relation_to_family(R1),
    FamExt = sofs:to_external(Fam),
    BackRel = sofs:to_external(sofs:family_to_relation(Fam)),
    UFam = sofs:to_external(sofs:union_of_family(Fam)),
    IFam = sofs:to_external(sofs:intersection_of_family(Fam)),
    %% Join & product
    J1 = sofs:relation([{a, 1}, {b, 2}], [{atom, integer}]),
    J2 = sofs:relation([{1, x}, {2, y}, {2, z}], [{integer, atom}]),
    Joined = sofs:to_external(sofs:join(J1, 2, J2, 1)),
    Prod = sofs:to_external(sofs:product(sofs:set([a, b]), sofs:set([1, 2], [integer]))),
    %% HOFs: specification, projection, substitution, partition, partition_family, family_specification, family_projection
    Nums = sofs:set([1, 2, 3, 4, 5, 6], [integer]),
    Evens = sofs:to_external(sofs:specification({external, fun(X) -> X rem 2 =:= 0 end}, Nums)),
    Proj = sofs:to_external(sofs:projection(fun(S) -> sofs:from_term(sofs:to_external(S) rem 3, integer) end, Nums)),
    Subst = sofs:to_external(sofs:substitution(fun(S) -> X = sofs:to_external(S), sofs:from_term(X * X, integer) end, sofs:set([1, 2, 3], [integer]))),
    Part = sofs:to_external(sofs:partition(fun(S) -> sofs:from_term(sofs:to_external(S) rem 2, integer) end, Nums)),
    PartF = sofs:to_external(sofs:partition_family(fun(S) -> sofs:from_term(sofs:to_external(S) rem 2, integer) end, Nums)),
    Part3 = begin
        {A3, B3} = sofs:partition(fun(S) -> sofs:from_term(sofs:to_external(S) rem 2, integer) end, Nums, sofs:set([0], [integer])),
        {sofs:to_external(A3), sofs:to_external(B3)}
    end,
    FamSpec = sofs:to_external(sofs:family_specification({external, fun(Vs) -> length(Vs) > 1 end}, Fam)),
    FamProj = sofs:to_external(sofs:family_projection(fun(Vs) -> sofs:from_term(sofs:no_elements(Vs), integer) end, Fam)),
    %% Digraph round-trip
    G = sofs:family_to_digraph(sofs:family([{a, [b, c]}, {b, [c]}, {c, []}])),
    FamFromG = sofs:to_external(sofs:digraph_to_family(G)),
    true = digraph:delete(G),
    {
        IsE, U, I, D, SD, SP, Sub,
        Dom, Rng, Conv, Img, InvImg, Res, DRes,
        Comp, InvF, ExtF,
        FamExt, BackRel, UFam, IFam,
        Joined, Prod,
        Evens, Proj, Subst, Part, PartF, Part3, FamSpec, FamProj,
        FamFromG,
        sofs:is_type(atom), sofs:is_type('_'), sofs:no_elements(S1),
        length(sofs:module_info(exports))
    }.

test_beam_lib() ->
    Sig = beam_lib:significant_chunks(),
    %% Build a minimal valid BEAM binary in memory
    {ok, Bin0} = beam_lib:build_module([
        {"AtU8", <<0,0,0,1,4,"demo">>},
        {"Code", <<0,0,0,16,0,0,0,0,0,0,0,1,0,0,0,1,0,0,0,0>>},
        {"StrT", <<>>},
        {"ImpT", <<0,0,0,0>>},
        {"ExpT", <<0,0,0,0>>},
        {"CInf", term_to_binary([{version, "1.0"}])}
    ]),
    Info0 = beam_lib:info(Bin0),
    Mod0 = proplists:get_value(module, Info0),
    ChunksInfo0 = proplists:get_value(chunks, Info0),
    {ok, demo, All0} = beam_lib:all_chunks(Bin0),
    {ok, {demo, Md5Demo}} = beam_lib:md5(Bin0),
    {ok, {demo, ChRes}} = beam_lib:chunks(Bin0, [atoms, exports, compile_info, attributes], [allow_missing_chunks]),
    {ok, {demo, StrippedBin}} = beam_lib:strip(Bin0),
    %% Verify stripped binary is readable (transparent gzip) and has same md5!
    {ok, {demo, Md5Stripped}} = beam_lib:md5(StrippedBin),
    CmpSame = beam_lib:cmp(Bin0, StrippedBin),
    %% Also check a real compiled .beam file from disk (phase_j_wave3h_native.beam)
    RealBeam = "beam_tests/ebin/phase_j_wave3h_native.beam",
    {ok, {phase_j_wave3h_native, RealMd5}} = beam_lib:md5(RealBeam),
    {ok, {phase_j_wave3h_native, RealChunks}} = beam_lib:chunks(RealBeam, [exports, attributes]),
    RealExps = proplists:get_value(exports, RealChunks),
    %% make_crypto_key + crypto_key_fun lifecycle
    CK = beam_lib:make_crypto_key(des3_cbc, "secret_key"),
    ok = beam_lib:crypto_key_fun(fun
        (init) -> ok;
        (clear) -> ok;
        ({debug_info, des3_cbc, demo, _}) -> "k123"
    end),
    GotKey = beam_lib:get_crypto_key({debug_info, des3_cbc, demo, "f"}),
    {ok, ok} = beam_lib:clear_crypto_key_fun(),
    ClearAgain = beam_lib:clear_crypto_key_fun(),
    {
        Sig, Mod0, ChunksInfo0, length(All0),
        Md5Demo, Md5Demo =:= Md5Stripped, CmpSame, ChRes,
        RealMd5, length(RealExps),
        CK, GotKey, ClearAgain,
        length(beam_lib:module_info(exports))
    }.

test_zip() ->
    Files = [
        {"a.txt", <<"hello world">>},
        {"dir/b.txt", <<"repeat repeat repeat repeat repeat repeat repeat">>}
    ],
    {ok, {"mem.zip", ZBin}} = zip:create("mem.zip", Files, [memory, {comment, "test-zip"}]),
    {ok, [{zip_comment, Comm}, {zip_file, N1, _FI1, _, _, _}, {zip_file, N2, _FI2, _, _, _}]} = zip:list_dir(ZBin),
    {ok, ExtAll} = zip:extract(ZBin, [memory]),
    {ok, ExtOne} = zip:extract(ZBin, [memory, {file_list, ["a.txt"]}]),
    %% Stateful zip_open / zip_list_dir / zip_get / zip_get_crc32 / zip_close
    {ok, ZH} = zip:zip_open(ZBin, [memory]),
    {ok, ZHList} = zip:zip_list_dir(ZH),
    {ok, ZGetAll} = zip:zip_get(ZH),
    {ok, ZGetOne} = zip:zip_get("a.txt", ZH),
    {ok, ZCrc} = zip:zip_get_crc32("a.txt", ZH),
    ok = zip:zip_close(ZH),
    %% zip:foldl/3 with real 0-arity GetInfo() & GetBin() callbacks!
    {ok, FoldRes} = zip:foldl(
        fun(Name, GetInfo, GetBin, Acc) ->
            FI = GetInfo(),
            Bin = GetBin(),
            [{Name, element(1, FI), element(2, FI), byte_size(Bin)} | Acc]
        end,
        [],
        {"mem.zip", ZBin}
    ),
    %% Disk round-trip
    ZipPath = "/tmp/w3h_native_test.zip",
    {ok, ZipPath} = zip:create(ZipPath, Files, []),
    {ok, DiskExt} = zip:extract(ZipPath, [memory]),
    _ = file:delete(ZipPath),
    {
        Comm, {N1, N2}, ExtAll, ExtOne,
        length(ZHList), ZGetAll, ZGetOne, ZCrc,
        FoldRes, DiskExt,
        length(zip:module_info(exports))
    }.

test_erl_tar() ->
    P1 = "/tmp/w3h_native_test.tar",
    P2 = "/tmp/w3h_native_test.tar.gz",
    P3 = "/tmp/w3h_native_stream.tar",
    ok = erl_tar:create(P1, [{"a.txt", <<"hello">>}, {"sub/b.txt", <<"world12345">>}]),
    {ok, TBin} = file:read_file(P1),
    {ok, Tbl1} = erl_tar:table(P1),
    {ok, TblBin} = erl_tar:table({binary, TBin}),
    {ok, Verb} = erl_tar:table({binary, TBin}, [verbose]),
    VerbSummary = [{N, Ty, Sz} || {N, Ty, Sz, _Mt, _Mo, _U, _G} <- Verb],
    {ok, Ext1} = erl_tar:extract({binary, TBin}, [memory]),
    {ok, ExtFilt} = erl_tar:extract({binary, TBin}, [memory, {files, ["sub/b.txt"]}]),
    %% Compressed .tar.gz round-trip
    ok = erl_tar:create(P2, [{"c.txt", <<"compressed tar content compressed tar content">>}], [compressed]),
    {ok, TBinGz} = file:read_file(P2),
    {ok, ExtGz} = erl_tar:extract({binary, TBinGz}, [memory, compressed]),
    %% open / add / close
    {ok, TD} = erl_tar:open(P3, [write]),
    ok = erl_tar:add(TD, <<"streamed">>, "s.txt", []),
    ok = erl_tar:close(TD),
    {ok, ExtStream} = erl_tar:extract(P3, [memory]),
    ErrStr = erl_tar:format_error(enoent),
    _ = file:delete(P1),
    _ = file:delete(P2),
    _ = file:delete(P3),
    {
        Tbl1, TblBin, VerbSummary, Ext1, ExtFilt,
        ExtGz, ExtStream, ErrStr,
        length(erl_tar:module_info(exports))
    }.

test_man_docs() ->
    Md = <<"# demo\n\nShort summary.\n\n## Description\n\nHello *world* and `code`.\n">>,
    Man1 = man_docs:markdown_to_manpage(Md, "/opt/erts/doc/demo.md", "3"),
    EmptyDoc = {docs_v1, 1, erlang, <<"text/markdown">>, none, #{}, []},
    ManNone = man_docs:module_to_manpage(demo, "/opt/erts/doc/demo.md", EmptyDoc, "3"),
    FullDoc = {docs_v1, 1, erlang, <<"text/markdown">>,
               #{<<"en">> => <<"# demo\n\nHello `demo`.\n">>},
               #{},
               [{{function, foo, 1}, 10, [<<"foo(X)">>], #{<<"en">> => <<"Returns X.\n">>}, #{}}]},
    ManFull = man_docs:module_to_manpage(demo, "/opt/erts/doc/demo.md", FullDoc, "3"),
    {
        Man1, ManNone,
        binary:match(ManFull, <<".TH demo 3">>) =/= nomatch,
        binary:match(ManFull, <<".SH FUNCTIONS">>) =/= nomatch,
        binary:match(ManFull, <<"foo(X)">>) =/= nomatch,
        length(man_docs:module_info(exports))
    }.
