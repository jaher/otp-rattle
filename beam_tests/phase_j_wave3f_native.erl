-module(phase_j_wave3f_native).
-export([
    test_ram_file/0,
    test_inet_dns/0,
    test_inet_dns_tsig/0,
    test_io_lib_format/0,
    test_io_lib_pretty/0,
    test_io_lib_fread/0,
    test_io_lib/0
]).

test_ram_file() ->
    {ok, Fd} = ram_file:open(<<"hello world">>, [read, write, binary]),
    Sz0 = ram_file:get_size(Fd),
    F0 = ram_file:get_file(Fd),
    R1 = ram_file:read(Fd, 5),
    P1 = ram_file:position(Fd, {cur, 1}),
    R2 = ram_file:read(Fd, 5),
    ok = ram_file:pwrite(Fd, 6, <<"BEAM!">>),
    PR1 = ram_file:pread(Fd, 0, 11),
    PR2 = ram_file:pread(Fd, [{0, 5}, {6, 5}]),
    ok = ram_file:pwrite(Fd, [{0, <<"HELLO">>}]),
    F1 = ram_file:get_file(Fd),
    {ok, 5} = ram_file:position(Fd, 5),
    ok = ram_file:truncate(Fd),
    Sz1 = ram_file:get_size(Fd),
    ok = ram_file:write(Fd, <<"123">>),
    SyncOk = {ram_file:sync(Fd), ram_file:datasync(Fd),
              ram_file:advise(Fd, 0, 8, normal), ram_file:allocate(Fd, 0, 8)},
    {ok, Fd2} = ram_file:open(<<>>, [read, write, binary]),
    {ok, 0} = ram_file:position(Fd, 0),
    CopyRes = ram_file:copy(Fd, Fd2, infinity),
    F2 = ram_file:get_file(Fd2),
    %% ipread_s32bu_p32bu test: size=4 at offset=8 -> payload <<"ABCD">>
    {ok, Fd3} = ram_file:open(<<4:32/big, 8:32/big, "ABCD">>, [read, write, binary]),
    IpR = ram_file:ipread_s32bu_p32bu(Fd3, 0, 64),
    ok = ram_file:close(Fd),
    ok = ram_file:close(Fd2),
    ok = ram_file:close(Fd3),
    {
        Sz0, F0, R1, P1, R2, PR1, PR2, F1, Sz1, SyncOk, CopyRes, F2, IpR,
        length(ram_file:module_info(exports))
    }.

test_inet_dns() ->
    H0 = inet_dns:make_header([{id, 1234}, {qr, false}, {opcode, 'query'}, {rd, true}]),
    Q0 = inet_dns:make_dns_query([{domain, "example.com"}, {type, a}, {class, in}]),
    RR0 = inet_dns:make_rr([{domain, "example.com"}, {type, a}, {class, in}, {ttl, 60}, {data, {93, 184, 216, 34}}]),
    M0 = inet_dns:make_msg([{header, H0}, {qdlist, [Q0]}, {anlist, [RR0]}]),
    Bin = inet_dns:encode(M0),
    {ok, M1} = inet_dns:decode(Bin),
    H1 = inet_dns:msg(M1, header),
    Id1 = inet_dns:header(H1, id),
    Qd1 = inet_dns:msg(M1, qdlist),
    An1 = inet_dns:msg(M1, anlist),
    [Q1] = Qd1,
    [RR1] = An1,
    Bin2 = iolist_to_binary(inet_dns:update_id(Bin, 4321)),
    {ok, M2} = inet_dns:decode(Bin2),
    Id2 = inet_dns:header(inet_dns:msg(M2, header), id),
    AlgEnc = inet_dns:encode_algname(sha256),
    AlgDec = inet_dns:decode_algname(AlgEnc),
    RTs = {inet_dns:record_type(M0), inet_dns:record_type(H0),
           inet_dns:record_type(Q0), inet_dns:record_type(RR0)},
    {
        Id1, Id2,
        inet_dns:dns_query(Q1, domain), inet_dns:dns_query(Q1, type),
        inet_dns:rr(RR1, type), inet_dns:rr(RR1, ttl), inet_dns:rr(RR1, data),
        AlgEnc, AlgDec, RTs,
        length(inet_dns:module_info(exports))
    }.

test_inet_dns_tsig() ->
    %% RFC 8945 client-sign + server-verify flow
    TsigClient0 = inet_dns_tsig:init([{key, {"test.key", <<"supersecretkey">>}}, {alg, sha256}]),
    TsigServer0 = inet_dns_tsig:init([{keys, [{"test.key", <<"supersecretkey">>}]}]),
    H0 = inet_dns:make_header([{id, 77}, {qr, false}, {opcode, 'query'}, {rd, true}]),
    Q0 = inet_dns:make_dns_query([{domain, "example.org"}, {type, a}, {class, in}]),
    M0 = inet_dns:make_msg([{header, H0}, {qdlist, [Q0]}]),
    Pkt0 = inet_dns:encode(M0),
    {ok, SignedPkt, _TsigClient1} = inet_dns_tsig:sign(Pkt0, TsigClient0),
    {ok, DecMsg} = inet_dns:decode(SignedPkt),
    VerifyRes = inet_dns_tsig:verify(SignedPkt, DecMsg, TsigServer0),
    VerifyOk = case VerifyRes of {ok, _} -> ok; Other -> Other end,
    %% Tamper a byte in the query body (offset 14, not header ID) and confirm verification fails
    <<Hdr14:14/binary, B14:8, Rest/binary>> = SignedPkt,
    BadPkt = <<Hdr14/binary, (B14 bxor 1):8, Rest/binary>>,
    BadRes = case inet_dns_tsig:verify(BadPkt, DecMsg, TsigServer0) of
        {error, _} -> rejected;
        OkOther -> OkOther
    end,
    {
        is_binary(SignedPkt),
        byte_size(SignedPkt) > byte_size(Pkt0),
        VerifyOk,
        BadRes,
        length(inet_dns_tsig:module_info(exports))
    }.

test_io_lib_format() ->
    F1 = lists:flatten(io_lib_format:fwrite("a=~w b=~-5s c=~.2f d=~.16B e=~# f=~~ g=~n",
        [42, "hi", 3.25, 255, 10])),
    F2 = lists:flatten(io_lib_format:fwrite("~p", [{ok, [1, 2, 3]}], [{chars_limit, 100}])),
    FB1 = io_lib_format:fwrite_bin("hi ~ts ~w", [<<"world">>, 99]),
    FB2 = io_lib_format:fwrite_bin("~w", [[1, 2, 3]], [{chars_limit, 50}]),
    {Sc, []} = io_lib_format:scan("x=~-4.2f ~p ~n", [1.5, ok]),
    Unsc = io_lib_format:unscan(Sc),
    B1 = lists:flatten(io_lib_format:build(Sc)),
    B2 = lists:flatten(io_lib_format:build(Sc, [{chars_limit, 100}])),
    BB1 = io_lib_format:build_bin(Sc),
    BB2 = io_lib_format:build_bin(Sc, [{chars_limit, 100}]),
    Fg = {io_lib_format:fwrite_g(0.0), io_lib_format:fwrite_g(1.5), io_lib_format:fwrite_g(-2.25)},
    Ind = {io_lib_format:indentation("abc\tdef\ngh", 0), io_lib_format:indentation(<<"12345">>, 3)},
    {
        F1, F2, FB1, FB2, Unsc, B1, B2, BB1, BB2, Fg, Ind,
        length(io_lib_format:module_info(exports))
    }.

test_io_lib_pretty() ->
    P1 = lists:flatten(io_lib_pretty:print({a, [1, 2, 3]})),
    P2 = lists:flatten(io_lib_pretty:print(#{b => 2, a => 1}, #{maps_order => ordered, line_length => 80})),
    P3 = lists:flatten(io_lib_pretty:print({1, 2, 3, 4}, 2, fun(_, _) -> no end)),
    P4 = lists:flatten(io_lib_pretty:print({a, b, c}, 1, 80, -1)),
    P5 = lists:flatten(io_lib_pretty:print({a, b}, 1, 80, -1, fun(_, _) -> no end)),
    P6 = lists:flatten(io_lib_pretty:print({a, b}, 1, 80, -1, -1, fun(_, _) -> no end)),
    {PB, _Sz, _Col} = io_lib_pretty:print_bin({x, [1, 2]}, #{line_length => 80}),
    If = io_lib_pretty:intermediate({a, 1}, -1, 50, fun(_, _) -> no end, unicode, false, undefined),
    W1 = lists:flatten(io_lib_pretty:write(If)),
    W2 = io_lib_pretty:write(If, {unicode, utf8}),
    {
        P1, P2, P3, P4, P5, P6, PB, W1, W2,
        length(io_lib_pretty:module_info(exports))
    }.

test_io_lib_fread() ->
    R1 = io_lib_fread:fread("~d ~s ~a ~f", "42 hello world 3.5 rest"),
    R2 = io_lib_fread:fread("~16u ~3c ~~ ~- ~l", "ff abc ~ -z"),
    R3 = io_lib_fread:fread("~# ~*d ~d", "16#1a 999 7"),
    R4 = io_lib_fread:fread("~d", "notanint"),
    %% Re-entrant fread/3
    {more, C1} = io_lib_fread:fread([], "12 ", "~d ~s"),
    {done, {ok, [12, "hi"]}, Rest1} = io_lib_fread:fread(C1, "hi\nnext", "~d ~s"),
    {done, eof, eof} = io_lib_fread:fread([], eof, "~d"),
    {
        R1, R2, R3, R4, Rest1,
        length(io_lib_fread:module_info(exports))
    }.

test_io_lib() ->
    %% Formatting & printing
    Fmt1 = lists:flatten(io_lib:format("~s=~w", ["k", 7])),
    Fmt2 = lists:flatten(io_lib:fwrite("~w", [[1, 2]], [{chars_limit, 50}])),
    BF1 = io_lib:bformat("~ts=~w", [<<"k">>, 7]),
    BF2 = io_lib:bfwrite("~w", [ok], [{chars_limit, 50}]),
    Sc = io_lib:scan_format("~w:~s", [1, "a"]),
    Unsc = io_lib:unscan_format(Sc),
    BT = lists:flatten(io_lib:build_text(Sc)),
    Pr = {lists:flatten(io_lib:print({a, 1})),
          lists:flatten(io_lib:print(#{b => 2, a => 1}, #{maps_order => ordered})),
          lists:flatten(io_lib:print({a, 1}, 1, 80, -1)),
          io_lib:bprint({a, 1}),
          io_lib:bprint(#{b => 2, a => 1}, #{maps_order => ordered})},
    %% Writing terms / atoms / chars / strings / binaries
    Wr = {lists:flatten(io_lib:write({a, 1})),
          lists:flatten(io_lib:write([1, 2, 3, 4], 2)),
          lists:flatten(io_lib:write({a, 1}, -1, false)),
          lists:flatten(io_lib:write({a, 1}, -1, unicode, undefined, -1)),
          io_lib:bwrite({a, 1}, []),
          io_lib:write_bin({a, 1}, -1, unicode, undefined, -1),
          io_lib:write_atom(hello),
          io_lib:write_atom('Foo'),
          io_lib:write_atom('maybe'),
          io_lib:write_atom_as_latin1(hello),
          io_lib:quote_atom(foo, "foo"),
          io_lib:quote_atom('maybe', "maybe")},
    Ch = {io_lib:write_char($a), io_lib:write_char($ ), io_lib:write_char($\n),
          io_lib:write_unicode_char($a), io_lib:write_latin1_char($a),
          io_lib:write_char_as_latin1(955)},
    St = {io_lib:write_string("a\"b\nc"),
          io_lib:write_string("hi", $'),
          io_lib:write_unicode_string("hi"),
          io_lib:write_latin1_string("hi"),
          io_lib:write_latin1_string("hi", $'),
          io_lib:write_string_as_latin1("a\x{3bb}"),
          io_lib:write_string_as_latin1("a\x{3bb}", $'),
          io_lib:bwrite_string("hi\"x", $", unicode),
          io_lib:write_string_bin("hi\"x", $", unicode)},
    {WB1, <<>>} = io_lib:write_binary(<<1, 2, 3>>, -1, -1),
    {WB2, <<>>} = io_lib:write_binary_bin(<<1, 2, 3>>, -1, -1, <<>>),
    %% Predicates & utilities
    Preds = {io_lib:char_list("abc"), io_lib:char_list([1, 2000000]),
             io_lib:latin1_char_list("abc"), io_lib:latin1_char_list([300]),
             io_lib:deep_char_list(["a", [$b, "c"]]),
             io_lib:deep_latin1_char_list(["a", [$b]]),
             io_lib:deep_unicode_char_list(["a", [955]]),
             io_lib:printable_list("abc"), io_lib:printable_list([0]),
             io_lib:printable_latin1_list("abc"),
             io_lib:printable_unicode_list([955]),
             io_lib:chars_length(["ab", <<"cd">>]),
             io_lib:nl(),
             io_lib:indentation("ab\tcd", 0)},
    Lim = {io_lib:limit_term([1, 2, 3, 4, 5], 3),
           io_lib:limit_term({a, b, c, d}, 2),
           lists:flatten(io_lib:format_prompt("ok> ")),
           lists:flatten(io_lib:format_prompt(prompt, latin1))},
    %% Collectors
    Col = {io_lib:collect_chars(start, "hello", 3),
           io_lib:collect_chars(start, <<"hello">>, unicode, 3),
           io_lib:collect_chars({list, "ba", 2}),
           io_lib:collect_chars_eager(start, "hi", unicode, 5),
           io_lib:collect_line(start, "hi\nrest", any),
           io_lib:collect_line(start, <<"hi\r\nrest">>, unicode, any),
           io_lib:collect_line_no_eol(start, "hi\r\nrest", unicode, any),
           io_lib:collect_line(any),
           io_lib:get_until(any),
           io_lib:get_until(start, "42 ok\nrest", {io_lib, fread, ["~d ~a"]})},
    {
        Fmt1, Fmt2, BF1, BF2, Unsc, BT, Pr, Wr, Ch, St,
        lists:flatten(WB1), WB2, Preds, Lim, Col,
        length(io_lib:module_info(exports))
    }.
