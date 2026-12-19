-module(phase_j_wave1_native).

-export([
    id/1,
    native_math_all26/0,
    native_base64_all13/0,
    native_proplists_all22/0,
    native_ordsets_all21/0
]).

%% Opaque identity function to prevent erlc from constant-folding math calls!
id(X) ->
    put(phase_j_opaque, X),
    get(phase_j_opaque).

approx(A, B, Eps) ->
    abs(A - B) =< Eps.

%% ── 1. `math` — ALL 26 / 26 OTP 29.2 exports (runtime non-constant inputs!) ─
native_math_all26() ->
    Zero = id(0.0),
    Half = id(0.5),
    One = id(1.0),
    Two = id(2.0),
    Four = id(4.0),
    Ten = id(10.0),
    Neg = id(-1.5),
    Pi = math:pi(),
    Tau = math:tau(),
    {
        approx(Pi, 3.141592653589793, 1.0e-12),
        approx(Tau, 2.0 * Pi, 1.0e-12),
        approx(math:sqrt(Four), 2.0, 1.0e-12),
        approx(math:pow(Two, id(3.5)), 11.313708498984761, 1.0e-9),
        approx(math:pow(id(-2.0), id(3)), -8.0, 1.0e-12),
        approx(math:exp(One), 2.718281828459045, 1.0e-12),
        approx(math:log(math:exp(Two)), 2.0, 1.0e-12),
        approx(math:log2(id(8.0)), 3.0, 1.0e-12),
        approx(math:log10(id(1000.0)), 3.0, 1.0e-11),
        approx(math:sin(Zero), 0.0, 1.0e-12),
        approx(math:sin(Pi / Two), 1.0, 1.0e-12),
        approx(math:cos(Zero), 1.0, 1.0e-12),
        approx(math:cos(Pi), -1.0, 1.0e-12),
        approx(math:tan(Pi / Four), 1.0, 1.0e-11),
        approx(math:asin(Half), Pi / 6.0, 1.0e-11),
        approx(math:acos(Half), Pi / 3.0, 1.0e-11),
        approx(math:atan(One), Pi / 4.0, 1.0e-11),
        approx(math:atan2(One, One), Pi / 4.0, 1.0e-11),
        approx(math:atan2(One, id(-1.0)), 3.0 * Pi / 4.0, 1.0e-11),
        approx(math:sinh(One), 1.1752011936438014, 1.0e-11),
        approx(math:cosh(One), 1.5430806348152437, 1.0e-11),
        approx(math:tanh(One), 0.7615941559557649, 1.0e-11),
        approx(math:asinh(math:sinh(id(1.2))), 1.2, 1.0e-10),
        approx(math:acosh(math:cosh(id(1.5))), 1.5, 1.0e-10),
        approx(math:atanh(Half), 0.5493061443340549, 1.0e-11),
        approx(math:erf(One), 0.8427007929497149, 1.0e-9),
        approx(math:erfc(One), 0.15729920705028513, 1.0e-9),
        math:ceil(id(3.2)),
        math:floor(Neg),
        approx(math:fmod(Ten, id(3.0)), 1.0, 1.0e-12),
        length(math:module_info(exports))
    }.

%% ── 2. `base64` — ALL 13 / 13 OTP 29.2 exports ──────────────────────────────
native_base64_all13() ->
    Bin = <<"OTP 29.2 in Rattle! ~?">>,
    E1 = base64:encode(Bin),
    D1 = base64:decode(E1),
    ES = base64:encode_to_string(Bin),
    DS = base64:decode_to_string(ES),
    UrlOpts = #{mode => urlsafe, padding => false},
    RawUrl = <<251, 255, 254, 1>>,
    EU = base64:encode(RawUrl, UrlOpts),
    DU = base64:decode(EU, UrlOpts),
    ESU = base64:encode_to_string(RawUrl, UrlOpts),
    DSU = base64:decode_to_string(ESU, UrlOpts),
    MimeIn = <<"SGVs\r\nbG8h!! ">>,
    MD1 = base64:mime_decode(MimeIn),
    MD2 = base64:mime_decode(<<EU/binary, "!!!">>, UrlOpts),
    MDS1 = base64:mime_decode_to_string(MimeIn),
    MDS2 = base64:mime_decode_to_string(<<EU/binary, "@@">>, UrlOpts),
    BadCaught = try base64:decode(<<"****">>) catch error:badarg -> badarg_ok end,
    {
        E1, D1 =:= Bin, ES, DS,
        EU, DU =:= RawUrl, ESU, DSU,
        MD1, MD2 =:= RawUrl, MDS1, MDS2,
        BadCaught,
        length(base64:module_info(exports))
    }.

%% ── 3. `proplists` — ALL 22 / 22 OTP 29.2 exports ───────────────────────────
native_proplists_all22() ->
    PL = [flag, {a, 1}, {b, 2}, {a, 3}, {c, true}, {d, false}, {xs, [1, 2]}, {xs, 3}, {k, x, y}],
    {
        proplists:property({flag, true}),
        proplists:property(flag, true),
        proplists:property(a, 10),
        proplists:unfold([flag, {a, 1}]),
        proplists:compact([{flag, true}, {a, 1}]),
        proplists:lookup(flag, PL),
        proplists:lookup(missing, PL),
        proplists:lookup_all(a, PL),
        proplists:is_defined(b, PL),
        proplists:is_defined(missing, PL),
        proplists:get_value(a, PL),
        proplists:get_value(missing, PL, fallback),
        proplists:get_all_values(a, PL),
        proplists:append_values(xs, PL),
        proplists:get_bool(flag, PL),
        proplists:get_bool(d, PL),
        ordsets:from_list(proplists:get_keys([flag, {a, 1}, {b, 2}, {a, 3}])),
        proplists:delete(a, [flag, {a, 1}, {b, 2}, {a, 3}]),
        proplists:substitute_aliases([{v, verbose}], [v, {a, 1}]),
        proplists:substitute_negations([{no_v, verbose}], [no_v, {no_v, false}]),
        proplists:expand([{fast, [opt, {lvl, 3}]}], [fast, keep]),
        proplists:normalize([v, no_dbg], [{aliases, [{v, verbose}]}, {negations, [{no_dbg, debug}]}]),
        proplists:split([flag, {a, 1}, {b, 2}, {a, 3}, extra], [a, b]),
        proplists:to_map([flag, {a, 1}, {a, 99}, {b, 2}]),
        proplists:to_map([v, {a, 1}], [{aliases, [{v, verbose}]}]),
        erlang:length(proplists:from_map(#{x => 1, y => 2})),
        length(proplists:module_info(exports))
    }.

%% ── 4. `ordsets` — ALL 21 / 21 OTP 29.2 exports (incl. HOFs via eval_fun_sync!)
native_ordsets_all21() ->
    S0 = ordsets:new(),
    S1 = ordsets:from_list([3, 1, 2, 1, 3]),
    S2 = ordsets:from_list([2, 3, 4]),
    S3 = ordsets:add_element(0, S1),
    S4 = ordsets:del_element(2, S3),
    U2 = ordsets:union(S1, S2),
    UL = ordsets:union([S1, S2, ordsets:from_list([5, 1])]),
    I2 = ordsets:intersection(S1, S2),
    IL = ordsets:intersection([S1, S2, ordsets:from_list([3, 9])]),
    Sub = ordsets:subtract(S1, S2),
    Folded = ordsets:fold(fun(X, Acc) -> Acc * 10 + X end, 0, S1),
    Filtered = ordsets:filter(fun(X) -> X rem 2 =:= 1 end, S1),
    FMap = ordsets:filtermap(fun(X) when X > 1 -> {true, X * 10}; (_) -> false end, S1),
    Mapped = ordsets:map(fun(X) -> 10 - X end, S1),
    {
        S0,
        ordsets:is_set(S1),
        ordsets:is_set([3, 1]),
        ordsets:is_empty(S0),
        ordsets:is_empty(S1),
        ordsets:size(S1),
        ordsets:to_list(S1),
        ordsets:is_element(2, S1),
        ordsets:is_element(9, S1),
        S3, S4, U2, UL, I2, IL, Sub,
        ordsets:is_disjoint(S1, ordsets:from_list([8, 9])),
        ordsets:is_disjoint(S1, S2),
        ordsets:is_subset(ordsets:from_list([1, 3]), S1),
        ordsets:is_equal(S1, ordsets:from_list([2, 3, 1])),
        Folded, Filtered, FMap, Mapped,
        length(ordsets:module_info(exports))
    }.
