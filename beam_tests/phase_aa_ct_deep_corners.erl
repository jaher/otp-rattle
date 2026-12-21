-module(phase_aa_ct_deep_corners).
%% Phase AA: Deep Functional Edge-Case Probing of Least-Exercised FULL Native Stdlib/Kernel Corners.
%% Exercises real functional edge cases (NOT just exports!) across crypto, compression/archives,
%% graph/sofs/collections, text/io_lib/json/uri/argparse, inet_dns/tsig/re, and calendar/filelib/beam_lib.
%% Runs with ZERO OTP .beam (NO-OTP-BEAM) and diffs =:= real Erlang/OTP 29.2.
-export([
    run_suite/0,
    tc_crypto_aead_ec_pbkdf2_deep/0,
    tc_compression_archives_beam_lib_deep/0,
    tc_sofs_graph_digraph_collections_deep/0,
    tc_io_lib_json_uri_argparse_deep/0,
    tc_inet_dns_tsig_re_deep/0,
    tc_calendar_filelib_filename_rand_deep/0
]).

run_suite() ->
    {tc_crypto_aead_ec_pbkdf2_deep(),
     tc_compression_archives_beam_lib_deep(),
     tc_sofs_graph_digraph_collections_deep(),
     tc_io_lib_json_uri_argparse_deep(),
     tc_inet_dns_tsig_re_deep(),
     tc_calendar_filelib_filename_rand_deep()}.

%% ── Group 1: crypto (AES-GCM, ChaCha20-Poly1305, PBKDF2-HMAC, Ed25519, X25519, SHA-256/512)

tc_crypto_aead_ec_pbkdf2_deep() ->
    Key16 = <<1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16>>,
    Iv12 = <<21,22,23,24,25,26,27,28,29,30,31,32>>,
    Aad = <<"phase_aa_aad">>,
    Plain = <<"secret_payload_for_aes_gcm_and_chacha">>,
    {Ct1, Tag1} = crypto:crypto_one_time_aead(aes_128_gcm, Key16, Iv12, Plain, Aad, true),
    Dec1 = crypto:crypto_one_time_aead(aes_128_gcm, Key16, Iv12, Ct1, Aad, Tag1, false),
    Tamper1 = crypto:crypto_one_time_aead(aes_128_gcm, Key16, Iv12, Ct1, <<"bad_aad">>, Tag1, false),

    Key32 = <<Key16/binary, Key16/binary>>,
    {Ct2, Tag2} = crypto:crypto_one_time_aead(chacha20_poly1305, Key32, Iv12, Plain, Aad, true),
    Dec2 = crypto:crypto_one_time_aead(chacha20_poly1305, Key32, Iv12, Ct2, Aad, Tag2, false),
    Tamper2 = crypto:crypto_one_time_aead(chacha20_poly1305, Key32, Iv12, Ct2, Aad, <<0:128>>, false),

    Pbk = crypto:pbkdf2_hmac(sha256, <<"password">>, <<"salt">>, 5, 32),
    Mac = crypto:mac(hmac, sha256, Key16, Plain),
    MacEq = crypto:hash_equals(Mac, crypto:mac(hmac, sha256, Key16, Plain)),
    {EdPub, EdPriv} = crypto:generate_key(eddsa, ed25519),
    Sig = crypto:sign(eddsa, none, Plain, [EdPriv, ed25519]),
    VerOk = crypto:verify(eddsa, none, Plain, Sig, [EdPub, ed25519]),
    VerBad = crypto:verify(eddsa, none, <<"other">>, Sig, [EdPub, ed25519]),
    {XPubA, XPrivA} = crypto:generate_key(ecdh, x25519),
    {XPubB, XPrivB} = crypto:generate_key(ecdh, x25519),
    ShA = crypto:compute_key(ecdh, XPubB, XPrivA, x25519),
    ShB = crypto:compute_key(ecdh, XPubA, XPrivB, x25519),
    {Ct1, Tag1, Dec1 =:= Plain, Tamper1, Ct2, Tag2, Dec2 =:= Plain, Tamper2,
     Pbk, Mac, MacEq, VerOk, VerBad, ShA =:= ShB, byte_size(ShA)}.

%% ── Group 2: zlib, zstd, zip, erl_tar, beam_lib

tc_compression_archives_beam_lib_deep() ->
    Data = binary:copy(<<"phase_aa_compressible_block_0123456789_">>, 25),
    Z1 = zlib:compress(Data),
    U1 = zlib:uncompress(Z1),
    Gz = zlib:gzip(Data),
    Guz = zlib:gunzip(Gz),
    Zs = zstd:compress(Data),
    Zsu = zstd:decompress(Zs),
    {ok, {_, ZipBin}} = zip:create("aa.zip", [{"f1.txt", <<"alpha">>}, {"sub/f2.txt", Data}], [memory]),
    {ok, ZipOut} = zip:unzip(ZipBin, [memory]),
    ZipSorted = lists:sort(ZipOut),
    %% erl_tar in-memory binary roundtrip
    TarPath = "/tmp/phase_aa_tar_" ++ integer_to_list(erlang:unique_integer([positive])) ++ ".tar",
    ok = erl_tar:create(TarPath, [{"t1.txt", <<"one">>}, {"t2.txt", <<"two_two">>}], []),
    {ok, TarOut} = erl_tar:extract(TarPath, [memory]),
    ok = file:delete(TarPath),
    %% beam_lib:build_module + chunks roundtrip
    {ok, FakeBeam} = beam_lib:build_module([{"AtU8", <<0,0,0,1,4,"fake">>}, {"Code", <<0,0,0,16,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>>}]),
    {ok, fake, Chunks} = beam_lib:all_chunks(FakeBeam),
    ChunkNames = lists:sort([N || {N, _} <- Chunks]),
    {U1 =:= Data, Guz =:= Data, iolist_to_binary(Zsu) =:= Data,
     ZipSorted, lists:sort(TarOut), ChunkNames}.

%% ── Group 3: sofs, graph, digraph, digraph_utils, gb_trees, gb_sets, queue, array

tc_sofs_graph_digraph_collections_deep() ->
    %% sofs relations: converse, composition, image, family
    R1 = sofs:relation([{a, 1}, {b, 2}, {a, 3}]),
    R2 = sofs:relation([{1, x}, {2, y}, {3, z}]),
    Comp = sofs:to_external(sofs:relative_product1(sofs:converse(R1), R2)),
    Img = sofs:to_external(sofs:image(R1, sofs:set([a]))),
    Fam = sofs:to_external(sofs:relation_to_family(R1)),
    %% graph (OTP 28+ immutable graph module) + digraph/digraph_utils
    G0 = graph:new(),
    G1 = lists:foldl(fun(V, Acc) -> graph:add_vertex(Acc, V) end, G0, [1, 2, 3, 4]),
    G2 = graph:add_edge(graph:add_edge(graph:add_edge(G1, 1, 2), 2, 3), 3, 4),
    GPath = graph:get_short_path(G2, 1, 4),
    GTop = graph:topsort(G2),
    DG = digraph:new(),
    lists:foreach(fun(V) -> digraph:add_vertex(DG, V) end, [a, b, c, d]),
    digraph:add_edge(DG, a, b), digraph:add_edge(DG, b, c), digraph:add_edge(DG, c, a), digraph:add_edge(DG, c, d),
    Sccs = lists:sort([lists:sort(S) || S <- digraph_utils:strong_components(DG)]),
    Reach = lists:sort(digraph_utils:reachable([a], DG)),
    true = digraph:delete(DG),
    %% gb_trees iterator_from + gb_sets union/intersection + array sparse_foldl
    T0 = lists:foldl(fun(K, Acc) -> gb_trees:insert(K, K * 10, Acc) end, gb_trees:empty(), [5, 1, 9, 3, 7]),
    {K3, V3, It2} = gb_trees:next(gb_trees:iterator_from(3, T0)),
    {K5, V5, _} = gb_trees:next(It2),
    S1 = gb_sets:from_list([1, 2, 3, 4]),
    S2 = gb_sets:from_list([3, 4, 5, 6]),
    SInter = gb_sets:to_list(gb_sets:intersection(S1, S2)),
    A0 = array:set(10, 100, array:set(2, 20, array:new([{default, 0}]))),
    ASum = array:sparse_foldl(fun(_I, V, Acc) -> V + Acc end, 0, A0),
    {lists:sort(Comp), Img, Fam, GPath, GTop, Sccs, Reach, {K3, V3, K5, V5}, SInter, ASum}.

%% ── Group 4: io_lib (format/pretty/fread), json (streaming + format), uri_string, argparse

tc_io_lib_json_uri_argparse_deep() ->
    Fmt = lists:flatten(io_lib:format("~-6s|~4..0B|~*.2f|~w", ["hi", 42, 6, 3.5, {a, 1}])),
    {ok, [Fr1, Fr2, Fr3], ""} = io_lib:fread("~d ~s ~f", "123 hello 4.25"),
    Pretty = lists:flatten(io_lib_pretty:print(#{a => [1, 2, 3], b => <<"ok">>})),
    %% json encode + decode + streaming decode_start/decode_continue
    JObj = #{<<"k">> => [1, true, null, <<"hello">>, #{<<"n">> => -7}]},
    JBin = iolist_to_binary(json:encode(JObj)),
    JDec = json:decode(JBin),
    <<Part1:10/binary, Part2/binary>> = JBin,
    {continue, JState} = json:decode_start(Part1, ok, #{}),
    {JStream, ok, <<>>} = json:decode_continue(Part2, JState),
    %% uri_string parse/normalize/resolve/query
    UriM = uri_string:parse("https://example.com:443/a/b/../c?x=1&y=two#frag"),
    UriNorm = uri_string:normalize("https://EXAMPLE.COM/a/b/../c"),
    UriRes = uri_string:resolve("../d?z=9", "https://example.com/a/b/c"),
    QDis = uri_string:dissect_query(<<"a=1&b=hello%20world">>),
    %% argparse parse with flags, positional, defaults
    Spec = #{arguments => [
        #{name => verbose, short => $v, type => boolean, default => false},
        #{name => count, short => $c, type => integer, default => 1},
        #{name => file, type => string}
    ]},
    {ok, ArgMap, _, _} = argparse:parse(["-v", "-c", "7", "input.erl"], Spec),
    {Fmt, {Fr1, Fr2, Fr3}, is_list(Pretty) andalso length(Pretty) > 5,
     JDec =:= JObj, JStream =:= JObj,
     maps:get(host, UriM), UriNorm, UriRes, QDis, ArgMap}.

%% ── Group 5: inet_dns, inet_dns_tsig, inet_parse, re (capture/named/lookahead/replace/split)

tc_inet_dns_tsig_re_deep() ->
    %% re: named captures, lookahead, replace, split
    {match, [CapAll, CapWord, CapNum]} = re:run(<<"key=val42;">>, <<"([a-z]+)([0-9]+)(?=;)">>, [{capture, all, binary}]),
    {match, [NamedV]} = re:run(<<"id:987">>, <<"id:(?<num>[0-9]+)">>, [{capture, [num], binary}]),
    ReRep = re:replace(<<"a1b22c333">>, <<"[0-9]+">>, <<"#">>, [global, {return, binary}]),
    ReSpl = re:split(<<"one::two::three">>, <<"::">>, [{return, binary}]),
    %% inet_parse: IPv4, IPv6, ntoa, domain
    {ok, Ip4} = inet_parse:ipv4strict_address("192.168.1.5"),
    {ok, Ip6} = inet_parse:ipv6strict_address("2001:db8::1"),
    Ntoa4 = inet_parse:ntoa(Ip4),
    DomOk = inet_parse:domain("sub.example.com"),
    %% inet_dns encode/decode roundtrip (query header + question)
    DnsRec = inet_dns:make_msg([
        {header, inet_dns:make_header([{id, 4242}, {qr, false}, {opcode, 'query'}, {rd, true}])},
        {qdlist, [inet_dns:make_dns_query([{domain, "example.com"}, {type, a}, {class, in}])]}
    ]),
    DnsBin = inet_dns:encode(DnsRec),
    {ok, DnsDec} = inet_dns:decode(DnsBin),
    Hdr = inet_dns:msg(DnsDec, header),
    HdrId = inet_dns:header(Hdr, id),
    %% inet_dns_tsig sign + verify roundtrip
    TsigSt = inet_dns_tsig:init([{key, {"k1", <<"0123456789abcdef">>}}, {alg, sha256}]),
    {ok, SignedPkt, _TsigSt2} = inet_dns_tsig:sign(DnsBin, TsigSt),
    {ok, SignedDec} = inet_dns:decode(SignedPkt),
    TsigVer = inet_dns_tsig:init([{keys, [{"k1", <<"0123456789abcdef">>}]}, {alg, sha256}]),
    {ok, _} = inet_dns_tsig:verify(SignedPkt, SignedDec, TsigVer),
    {CapAll, CapWord, CapNum, NamedV, ReRep, ReSpl, Ip4, Ip6, Ntoa4, DomOk, HdrId}.

%% ── Group 6: calendar (RFC 3339 + ISO week), filename, filelib, rand (exsss + jump)

tc_calendar_filelib_filename_rand_deep() ->
    RfcStr = calendar:system_time_to_rfc3339(1700000000, [{unit, second}, {offset, "Z"}]),
    RfcBack = calendar:rfc3339_to_system_time(RfcStr, [{unit, second}]),
    IsoW = calendar:iso_week_number({2026, 12, 21}),
    Dow = calendar:day_of_the_week({2026, 12, 21}),
    FnJ = filename:join(["/a/b", "c/", "d.erl"]),
    FnB = filename:basename("/a/b/c/d.erl", ".erl"),
    FnE = filename:extension("/a/b/c/d.erl"),
    FnS = filename:split("/a/b/c"),
    RelSafe = filelib:safe_relative_path("a/b/../c/d.txt", "/tmp"),
    RelUnsafe = filelib:safe_relative_path("../escape.txt", "/tmp"),
    %% Deterministic rand:exsss sequence + jump
    RS0 = rand:seed_s(exsss, {11, 22, 33}),
    {RV1, RS1} = rand:uniform_s(1000, RS0),
    {RV2, _} = rand:uniform_s(1000, RS1),
    RSJ = rand:jump(RS0),
    {RVJ, _} = rand:uniform_s(1000, RSJ),
    {RfcStr, RfcBack, IsoW, Dow, FnJ, FnB, FnE, FnS, RelSafe, RelUnsafe, RV1, RV2, RVJ}.
