-module(phase_j_wave6_native).
-export([
    test_erl_scan_and_parse/0,
    test_erl_eval_and_eval_bits/0,
    test_erl_pp_lint_and_expand_records/0,
    test_epp_and_ms_transform/0,
    test_qlc_and_w6_exports/0
]).

%% ── Test 1: erl_scan + erl_parse ───────────────────────────────────────────
test_erl_scan_and_parse() ->
    {ok, T1, L1} = erl_scan:string("1 + 2 * 3."),
    Cat = erl_scan:category(hd(T1)),
    Sym = erl_scan:symbol(hd(T1)),
    Lin = erl_scan:line(hd(T1)),
    Rw = {erl_scan:reserved_word('case'), erl_scan:reserved_word(hello)},
    {ok, E1} = erl_parse:parse_exprs(T1),
    {ok, T2, _} = erl_scan:string("{a, [1, <<\"hi\">>], #{k => 42}}."),
    {ok, Term2} = erl_parse:parse_term(T2),
    Abs2 = erl_parse:abstract(Term2),
    Norm2 = erl_parse:normalise(Abs2),
    {ok, T3, _} = erl_scan:string("foo(X) when is_integer(X) -> X + 1."),
    {ok, F3} = erl_parse:parse_form(T3),
    Precs = {
        erl_parse:inop_prec('+'),
        erl_parse:preop_prec('-'),
        erl_parse:func_prec(),
        erl_parse:max_prec()
    },
    {L1, Cat, Sym, Lin, Rw, E1, Term2, Norm2, element(1, F3), element(3, F3), element(4, F3), Precs}.

%% ── Test 2: erl_eval + eval_bits ───────────────────────────────────────────
test_erl_eval_and_eval_bits() ->
    B0 = erl_eval:new_bindings(),
    B1 = erl_eval:add_binding('X', 10, B0),
    B2 = erl_eval:add_binding('Y', 5, B1),
    GotX = erl_eval:binding('X', B2),
    GotZ = erl_eval:binding('Z', B2),
    B3 = erl_eval:del_binding('Y', B2),
    BsList = erl_eval:bindings(B3),
    {ok, T1, _} = erl_scan:string("lists:sum([A * 2 || A <- [1, 2, 3, 4], A > 1]) + X."),
    {ok, E1} = erl_parse:parse_exprs(T1),
    {value, V1, _} = erl_eval:exprs(E1, B3),
    {ok, T2, _} = erl_scan:string("case {ok, 7} of {ok, N} when N > 5 -> N * 6; _ -> 0 end."),
    {ok, E2} = erl_parse:parse_exprs(T2),
    {value, V2, _} = erl_eval:exprs(E2, []),
    {ok, T3, _} = erl_scan:string("try 1 + 2 of 3 -> tri_ok catch _:_ -> fail end."),
    {ok, E3} = erl_parse:parse_exprs(T3),
    {value, V3, _} = erl_eval:exprs(E3, []),
    %% eval_bits
    {ok, TB, _} = erl_scan:string("<<1:4, 2:4>>."),
    {ok, [{bin, _, Fields}]} = erl_parse:parse_exprs(TB),
    {value, Bin, _} = eval_bits:expr_grp(Fields, [], fun(E, Bs) -> erl_eval:expr(E, Bs) end),
    Const1 = erl_eval:is_constant_expr({integer, 1, 99}),
    Const2 = erl_eval:is_constant_expr({var, 1, 'X'}),
    {GotX, GotZ, BsList, V1, V2, V3, Bin, Const1, Const2}.

%% ── Test 3: erl_pp + erl_lint + erl_expand_records ─────────────────────────
test_erl_pp_lint_and_expand_records() ->
    {ok, TE, _} = erl_scan:string("1 + 2."),
    {ok, [E]} = erl_parse:parse_exprs(TE),
    PPE = lists:flatten(erl_pp:expr(E)),
    {ok, TM, _} = erl_scan:string("-module(w6_demo)."),
    {ok, FM} = erl_parse:parse_form(TM),
    {ok, TX, _} = erl_scan:string("-export([f/1])."),
    {ok, FX} = erl_parse:parse_form(TX),
    {ok, TF, _} = erl_scan:string("f(X) -> X * 2."),
    {ok, FF} = erl_parse:parse_form(TF),
    PPF = lists:flatten(erl_pp:form(FF)),
    LintOk = erl_lint:module([FM, FX, FF]),
    GT1 = erl_lint:is_guard_test({call, 1, {atom, 1, is_integer}, [{var, 1, 'X'}]}),
    GT2 = erl_lint:is_guard_test({call, 1, {atom, 1, foo}, [{var, 1, 'X'}]}),
    %% erl_expand_records
    {ok, TR, _} = erl_scan:string("-record(pt, {x = 0, y = 0})."),
    {ok, FR} = erl_parse:parse_form(TR),
    {ok, TMake, _} = erl_scan:string("mk() -> #pt{x = 7}."),
    {ok, FMake} = erl_parse:parse_form(TMake),
    Expanded = erl_expand_records:module([FM, FR, FMake], []),
    %% Extract expanded body of mk/0
    {function, _, mk, 0, [{clause, _, [], [], [BodyExp]}]} = lists:last(Expanded),
    ValExp = erl_parse:normalise(BodyExp),
    {PPE, PPF, LintOk, GT1, GT2, ValExp}.

%% ── Test 4: epp + ms_transform ─────────────────────────────────────────────
test_epp_and_ms_transform() ->
    DefEnc = epp:default_encoding(),
    EncStr = {epp:encoding_to_string(utf8), epp:encoding_to_string(latin1)},
    ReadEnc = {
        epp:read_encoding_from_binary(<<"%% coding: utf-8\n-module(a).\n">>),
        epp:read_encoding_from_binary(<<"%% coding: latin-1\n-module(a).\n">>),
        epp:read_encoding_from_binary(<<"-module(a).\n">>)
    },
    TmpPath = "/tmp/w6_epp_test.erl",
    ok = file:write_file(TmpPath, <<"-module(w6_epp_test).\n-export([hi/0]).\nhi() -> 42.\n">>),
    {ok, EppForms} = epp:parse_file(TmpPath, []),
    _ = file:delete(TmpPath),
    HasEof = (element(1, lists:last(EppForms)) =:= eof),
    %% ms_transform
    MsInfo = ms_transform:parse_transform_info(),
    {ok, TMs, _} = erl_scan:string("fun({X, Y}) when X > 1 -> Y end."),
    {ok, [{'fun', _, {clauses, Cs}}]} = erl_parse:parse_exprs(TMs),
    Ms = ms_transform:transform_from_shell(ets, Cs, []),
    RunMs = ets:match_spec_run([{1, a}, {2, b}, {5, c}], ets:match_spec_compile(Ms)),
    {DefEnc, EncStr, ReadEnc, length(EppForms) >= 4, HasEof, MsInfo, Ms, RunMs}.

%% ── Test 5: qlc + qlc_pt + exact export counts for all 11 Wave 6 modules ───
test_qlc_and_w6_exports() ->
    App1 = qlc:e(qlc:append([[1, 2], [3, 4]])),
    App2 = qlc:eval(qlc:append([10, 20], [30])),
    Sorted = qlc:e(qlc:sort([3, 1, 4, 1, 5, 9, 2])),
    KeySorted = qlc:e(qlc:keysort(2, [{a, 3}, {b, 1}, {c, 2}])),
    FoldSum = qlc:fold(fun(X, Acc) -> X + Acc end, 0, qlc:append([[1, 2, 3], [4, 5]])),
    Cur = qlc:cursor(qlc:append([[10, 20], [30, 40, 50]])),
    A1 = qlc:next_answers(Cur, 2),
    A2 = qlc:next_answers(Cur, 2),
    A3 = qlc:next_answers(Cur, 5),
    ok = qlc:delete_cursor(Cur),
    QlcInfo = qlc:parse_transform_info(),
    PtLen = length(qlc_pt:parse_transform([{attribute, 1, module, m}], [])),
    Mods = [erl_scan, erl_parse, erl_eval, eval_bits, erl_pp, erl_lint,
            erl_expand_records, epp, ms_transform, qlc, qlc_pt],
    Counts = [{M, length(M:module_info(exports))} || M <- Mods],
    {App1, App2, Sorted, KeySorted, FoldSum, {A1, A2, A3}, QlcInfo, PtLen, Counts}.
