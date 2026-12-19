-module(phase_j_wave3_native).

-export([
    native_array_all50/0,
    native_json_all23/0,
    native_uri_string_all17/0,
    native_erl_signal_handler_all7/0,
    native_error_handler_all5/0,
    native_standard_error_all3/0,
    native_crypto_expanded/0,
    native_start_timer_abs/0
]).

%% ── 1. `array` — ALL 50 exports (34 pure + 16 HOFs) ─────────────────────────
native_array_all50() ->
    A0 = array:new(),
    A1 = array:new(4),
    A2 = array:new(3, {default, 0}),
    A3 = array:new([{size, 2}, {fixed, false}, {default, none}]),
    B0 = array:set(2, 20, array:set(0, 10, A0)),
    B1 = array:append(30, B0),
    B2 = array:prepend(5, B1),
    B3 = array:reset(1, B2),
    B4 = array:resize(6, B3),
    B5 = array:resize(B4),
    B6 = array:fix(B5),
    B7 = array:relax(B6),
    C0 = array:from_list([10, undefined, 30, 40]),
    C1 = array:from_list([1, 0, 3], 0),
    C2 = array:from_orddict([{0, a}, {2, c}]),
    C3 = array:from_orddict([{1, x}, {3, z}], nil),
    C4 = array:from(fun(S) when S < 3 -> {S * 10, S + 1}; (_) -> done end, 0),
    C5 = array:from(fun(S) when S < 2 -> {S + 1, S + 1}; (_) -> done end, 0, 0),
    M1 = array:map(fun(I, V) -> {I, V} end, array:from_list([a, undefined, c])),
    M2 = array:sparse_map(fun(I, V) -> {I, V} end, array:from_list([a, undefined, c])),
    FL3 = array:foldl(fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    FL5 = array:foldl(1, 2, fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    SFL3 = array:sparse_foldl(fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    SFL5 = array:sparse_foldl(0, 2, fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    FR3 = array:foldr(fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    FR5 = array:foldr(1, 2, fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    SFR3 = array:sparse_foldr(fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    SFR5 = array:sparse_foldr(0, 2, fun(I, V, Acc) -> [{I, V} | Acc] end, [], C0),
    {MFL3A, MFL3Acc} = array:mapfoldl(fun(I, V, Acc) -> {{I, V}, Acc + 1} end, 0, array:from_list([10, 20])),
    {MFL5A, MFL5Acc} = array:mapfoldl(1, 2, fun(I, V, Acc) -> {V, [{I, V} | Acc]} end, [], C0),
    {SMFL3A, SMFL3Acc} = array:sparse_mapfoldl(fun(_I, V, Acc) -> {V + 1, Acc + V} end, 0, C0),
    {SMFL5A, SMFL5Acc} = array:sparse_mapfoldl(0, 2, fun(_I, V, Acc) -> {V + 1, Acc + V} end, 0, C0),
    {MFR3A, MFR3Acc} = array:mapfoldr(fun(I, V, Acc) -> {{I, V}, [I | Acc]} end, [], array:from_list([10, 20])),
    {MFR5A, MFR5Acc} = array:mapfoldr(1, 2, fun(I, V, Acc) -> {V, [{I, V} | Acc]} end, [], C0),
    {SMFR3A, SMFR3Acc} = array:sparse_mapfoldr(fun(_I, V, Acc) -> {V + 2, [V | Acc]} end, [], C0),
    {SMFR5A, SMFR5Acc} = array:sparse_mapfoldr(0, 2, fun(_I, V, Acc) -> {V + 2, [V | Acc]} end, [], C0),
    {
        array:is_array(A0),
        array:is_array([1, 2]),
        array:size(A1),
        array:default(A2),
        array:default(A3),
        array:is_fix(A1),
        array:is_fix(A3),
        array:is_fix(B6),
        array:is_fix(B7),
        array:get(0, B2),
        array:get(2, B3),
        array:to_list(B3),
        array:sparse_to_list(B3),
        array:sparse_size(B4),
        array:size(B5),
        array:to_list(array:shift(1, array:from_list([10, 20, 30]))),
        array:to_list(array:shift(-1, array:from_list([10, 20, 30]))),
        array:to_list(array:slice(1, 2, array:from_list([a, b, c, d]))),
        array:to_list(array:concat(array:from_list([1, 2]), array:from_list([3, 4]))),
        array:to_list(array:concat([array:from_list([1]), array:from_list([2, 3])])),
        array:to_orddict(C2),
        array:sparse_to_orddict(C3),
        array:to_list(C1),
        array:to_list(C4),
        array:to_list(C5),
        array:to_list(array:upgrade(C4)),
        array:to_list(M1),
        array:to_list(M2),
        FL3, FL5, SFL3, SFL5, FR3, FR5, SFR3, SFR5,
        array:to_list(MFL3A), MFL3Acc,
        array:to_list(MFL5A), MFL5Acc,
        array:to_list(SMFL3A), SMFL3Acc,
        array:to_list(SMFL5A), SMFL5Acc,
        array:to_list(MFR3A), MFR3Acc,
        array:to_list(MFR5A), MFR5Acc,
        array:to_list(SMFR3A), SMFR3Acc,
        array:to_list(SMFR5A), SMFR5Acc,
        length(array:module_info(exports))
    }.

%% ── 2. `json` — ALL 23 exports ──────────────────────────────────────────────
native_json_all23() ->
    Enc1 = json:decode(iolist_to_binary(json:encode(#{a => [1, true, false, null, <<"hi">>], b => 42}))),
    Enc2 = iolist_to_binary(json:encode([1, 2, 3], fun json:encode_value/2)),
    EncAtom = iolist_to_binary(json:encode_atom(hello, fun json:encode_value/2)),
    EncInt = iolist_to_binary(json:encode_integer(-98765432101234567890)),
    EncFlt = iolist_to_binary(json:encode_float(1.5)),
    EncBin = iolist_to_binary(json:encode_binary(<<"a\"b\nc">>)),
    EncBinEsc = iolist_to_binary(json:encode_binary_escape_all(<<"hi">>)),
    EncList = iolist_to_binary(json:encode_list([1, 2], fun json:encode_value/2)),
    EncMap = iolist_to_binary(json:encode_map(#{k => 1}, fun json:encode_value/2)),
    EncMapChk = iolist_to_binary(json:encode_map_checked(#{k => 1}, fun json:encode_value/2)),
    EncKVL = iolist_to_binary(json:encode_key_value_list([{a, 1}, {b, 2}], fun json:encode_value/2)),
    EncKVLChk = iolist_to_binary(json:encode_key_value_list_checked([{a, 1}, {b, 2}], fun json:encode_value/2)),
    Fmt1 = iolist_to_binary(json:format(#{a => [1, 2]})),
    Fmt2 = iolist_to_binary(json:format(#{a => 1}, #{indent => 4})),
    Fmt3 = iolist_to_binary(json:format(#{a => 1}, fun json:format_value/3, #{indent => 2})),
    FmtKVL = iolist_to_binary(json:format_key_value_list([{x, 10}], fun json:format_value/3, #{indent => 2, level => 0, max => 100, col => 0})),
    FmtKVLChk = iolist_to_binary(json:format_key_value_list_checked([{x, 10}], fun json:format_value/3, #{indent => 2, level => 0, max => 100, col => 0})),
    Dec1 = json:decode(<<"{\"a\":[1,true,false,null,\"hi\"],\"b\":-42,\"c\":1.5}">>),
    {Dec3, Acc3, Rest3} = json:decode(<<"[1, 2]  ">>, ok, #{}),
    {continue, Cont} = json:decode_start(<<"{\"k\": ">>, ok, #{}),
    {DecS, AccS, RestS} = json:decode_continue(<<"123}">>, Cont),
    {
        Enc1, Enc2, EncAtom, EncInt, EncFlt, EncBin, EncBinEsc,
        EncList, EncMap, EncMapChk, EncKVL, EncKVLChk,
        Fmt1, Fmt2, Fmt3, FmtKVL, FmtKVLChk,
        Dec1, {Dec3, Acc3, Rest3}, {DecS, AccS, RestS},
        length(json:module_info(exports))
    }.

%% ── 3. `uri_string` — ALL 17 exports ────────────────────────────────────────
native_uri_string_all17() ->
    U = "HTTP://User@Example.COM:8080/a/b/../c?k=1&x=hello%20world#frag",
    P = uri_string:parse(U),
    PB = uri_string:parse(<<"https://example.org/p?q=v#f">>),
    Rec = uri_string:recompose(P),
    Norm1 = uri_string:normalize(U),
    Norm2 = uri_string:normalize(U, [return_map]),
    Res2 = uri_string:resolve("../d/e", "http://example.com/a/b/c"),
    Res3 = uri_string:resolve("../d/e", "http://example.com/a/b/c", [return_map]),
    Q1 = uri_string:quote("a b/c?d=e"),
    Q2 = uri_string:quote("a b/c", "/"),
    UQ = uri_string:unquote("a%20b%2Fc"),
    PD = uri_string:percent_decode("hello%20world%21"),
    CQ1 = uri_string:compose_query([{"a", "1 2"}, {"b", true}]),
    CQ2 = uri_string:compose_query([{"a", "1"}], [{encoding, utf8}]),
    DQ = uri_string:dissect_query("a=1+2&b&c=x%20y"),
    TC = uri_string:transcode(<<"hello">>, [{in_encoding, utf8}, {out_encoding, utf8}]),
    AC = length(uri_string:allowed_characters()),
    {
        P, PB, Rec, Norm1, Norm2, Res2, Res3,
        Q1, Q2, UQ, PD, CQ1, CQ2, DQ, TC, AC,
        uri_string:is_host($a),
        uri_string:is_host($ ),
        uri_string:is_path($/),
        uri_string:is_path($?),
        length(uri_string:module_info(exports))
    }.

%% ── 4. `erl_signal_handler` — ALL 7 exports ─────────────────────────────────
native_erl_signal_handler_all7() ->
    {ok, St0} = erl_signal_handler:init([]),
    {ok, St1} = erl_signal_handler:handle_event(sigwinch, St0),
    {ok, ok, St2} = erl_signal_handler:handle_call(ping, St1),
    {ok, St3} = erl_signal_handler:handle_info(msg, St2),
    {ok, St4} = erl_signal_handler:code_change(old, St3, extra),
    TermRes = erl_signal_handler:terminate(normal, St4),
    StartRes = erl_signal_handler:start(),
    {St0, St4, TermRes, StartRes, length(erl_signal_handler:module_info(exports))}.

%% ── 5. `error_handler` — ALL 5 exports ──────────────────────────────────────
native_error_handler_all5() ->
    R1 = try error_handler:undefined_function(no_such_mod_xyz, foo, [1])
         catch error:undef -> undef end,
    R2 = try error_handler:raise_undef_exception(no_such_mod_xyz, foo, [1])
         catch error:undef -> undef end,
    R3 = try error_handler:stub_function(no_such_mod_xyz, foo, [1])
         catch exit:{undef, _} -> undef_exit end,
    R4 = error_handler:undefined_function(lists, reverse, [[1, 2, 3]]),
    R5 = try error_handler:breakpoint(lists, sum, [[10, 20, 30]])
         catch exit:{noproc, _} -> noproc end,
    R6 = error_handler:undefined_lambda(lists, fun(X) -> X * 2 end, [21]),
    {R1, R2, R3, R4, R5, R6, length(error_handler:module_info(exports))}.

%% ── 6. `standard_error` — ALL 3 exports + host fd 2 io_request ──────────────
native_standard_error_all3() ->
    Pid = whereis(standard_error),
    Alive = is_pid(Pid) andalso is_process_alive(Pid),
    StartRes = case standard_error:start_link() of
                   {error, {already_started, P}} when is_pid(P) -> already_started;
                   Other -> Other
               end,
    Ref = make_ref(),
    Pid ! {io_request, self(), Ref, {put_chars, unicode, <<>>}},
    IoRep = receive {io_reply, Ref, Rep} -> Rep after 1000 -> timeout end,
    Ref2 = make_ref(),
    Pid ! {io_request, self(), Ref2, getopts},
    OptsRep = receive {io_reply, Ref2, Opts} -> is_list(Opts) after 1000 -> timeout end,
    TermRes = standard_error:terminate(normal, state),
    {Alive, StartRes, IoRep, OptsRep, TermRes, length(standard_error:module_info(exports))}.

%% ── 7. Expanded `crypto` (SHA-224/384/512, HMAC, PBKDF2, AES ECB/CBC/CTR/GCM)
native_crypto_expanded() ->
    H224 = crypto:hash(sha224, <<"abc">>),
    H384 = crypto:hash(sha384, <<"abc">>),
    H512 = crypto:hash(sha512, <<"abc">>),
    M512 = crypto:mac(hmac, sha512, <<"key">>, <<"The quick brown fox jumps over the lazy dog">>),
    PBK = crypto:pbkdf2_hmac(sha256, <<"password">>, <<"salt">>, 2, 16),
    I224 = crypto:hash_info(sha224),
    I384 = crypto:hash_info(sha384),
    I512 = crypto:hash_info(sha512),
    K16 = <<0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15>>,
    K32 = <<0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31>>,
    IV16 = <<16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31>>,
    IV12 = <<1,2,3,4,5,6,7,8,9,10,11,12>>,
    P16 = <<"0123456789abcdef">>,
    Cecb = crypto:crypto_one_time(aes_128_ecb, K16, P16, true),
    Decb = crypto:crypto_one_time(aes_128_ecb, K16, Cecb, false),
    Ccbc = crypto:crypto_one_time(aes_256_cbc, K32, IV16, P16, true),
    Dcbc = crypto:crypto_one_time(aes_256_cbc, K32, IV16, Ccbc, false),
    Cctr = crypto:crypto_one_time(aes_128_ctr, K16, IV16, <<"hello aes-ctr!">>, true),
    Dctr = crypto:crypto_one_time(aes_128_ctr, K16, IV16, Cctr, false),
    {Cgcm, Tag} = crypto:crypto_one_time_aead(aes_256_gcm, K32, IV12, <<"secret payload">>, <<"auth-hdr">>, true),
    Dgcm = crypto:crypto_one_time_aead(aes_256_gcm, K32, IV12, Cgcm, <<"auth-hdr">>, Tag, false),
    BadGcm = crypto:crypto_one_time_aead(aes_256_gcm, K32, IV12, Cgcm, <<"tampered">>, Tag, false),
    {
        H224, H384, H512, M512, PBK, I224, I384, I512,
        Cecb, Decb =:= P16,
        Ccbc, Dcbc =:= P16,
        Cctr, Dctr =:= <<"hello aes-ctr!">>,
        Cgcm, Tag, Dgcm =:= <<"secret payload">>, BadGcm
    }.

%% ── 8. `erlang:start_timer/4` & `send_after/4` with `[{abs, true}]` ─────────
native_start_timer_abs() ->
    Now = erlang:monotonic_time(millisecond),
    T1 = erlang:start_timer(Now + 10, self(), abs_ping, [{abs, true}]),
    R1 = receive {timeout, T1, abs_ping} -> ok after 2000 -> timeout end,
    T2 = erlang:send_after(Now + 10, self(), abs_after, [{abs, true}]),
    R2 = receive abs_after -> is_reference(T2) after 2000 -> timeout end,
    {R1, R2}.
