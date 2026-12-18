-module(phase_b_suite).
-export([
    test_arith/0,
    test_bigint/0,
    test_float/0,
    test_order/0,
    test_lists/0,
    test_tuples_records/0,
    test_maps/0,
    test_bit_syntax/0,
    test_closures/0,
    test_tail_rec/0,
    test_exceptions/0,
    test_proc_mailbox/0,
    test_links_monitors/0,
    test_pdict_reg/0,
    test_ets/0,
    test_all/0
]).

-record(person, {name = anon, age = 0, role = user}).

test_arith() ->
    A = 10 + 32,
    B = (100 - 58) * 3,
    C = 127 div 10,
    D = 127 rem 10,
    E = -127 div 10,
    F = -127 rem 10,
    G = (16#FF band 16#0F) bor (16#A0 bxor 16#50),
    H = (1 bsl 10) bsr 3,
    I = bnot 0,
    {A, B, C, D, E, F, G, H, I}.

test_bigint() ->
    Big1 = 1 bsl 100,
    Big2 = Big1 + 12345678901234567890,
    Big3 = Big2 - Big1,
    Big4 = 100000000000000000000 * 100000000000000000000,
    Q = Big4 div 100000000000000000000,
    R = (Big4 + 77) rem 100000000000000000000,
    Fac = fact(30, 1),
    {Big3, Q == 100000000000000000000, R, Fac}.

fact(0, Acc) -> Acc;
fact(N, Acc) -> fact(N - 1, N * Acc).

test_float() ->
    X = 1.5 + 2.25,
    Y = 7 / 2,
    Z = trunc(3.75),
    W = floor(-2.3),
    C = ceil(2.3),
    R1 = round(2.6),
    R2 = round(-2.6),
    Eq1 = (42 == 42.0),
    Eq2 = (42 =:= 42.0),
    Eq3 = (42 =/= 42.0),
    {X == 3.75, Y == 3.5, Z, W, C, R1, R2, Eq1, Eq2, Eq3}.

test_order() ->
    [
        1 < 2,
        1 < a,
        a < {1},
        {1} < #{},
        #{} < [],
        [] < [1],
        [1] < <<1>>,
        1 == 1.0,
        1 =:= 1.0,
        {1, a} < {1, b},
        {1, b} < {1, 2, 3}
    ].

test_lists() ->
    L = [1, 2, 3, 4, 5],
    Sum = sum_list(L, 0),
    Rev = rev_list(L, []),
    Comp = [X * X || X <- L, X rem 2 =:= 1],
    App = [1, 2] ++ [3, 4],
    Sub = [1, 2, 3, 2, 4] -- [2, 4],
    {Sum, Rev, Comp, App, Sub, length(L), hd(L), tl(L)}.

sum_list([], Acc) -> Acc;
sum_list([H | T], Acc) -> sum_list(T, Acc + H).

rev_list([], Acc) -> Acc;
rev_list([H | T], Acc) -> rev_list(T, [H | Acc]).

test_tuples_records() ->
    T1 = {a, b, c},
    T2 = setelement(2, T1, z),
    P1 = #person{name = alice, age = 30},
    P2 = P1#person{age = 31, role = admin},
    #person{name = Name, age = Age, role = Role} = P2,
    {tuple_size(T1), element(2, T1), T2, Name, Age, Role, is_record(P2, person, 4)}.

test_maps() ->
    M0 = #{a => 1, b => 2},
    M1 = M0#{b := 20, c => 30},
    #{a := A, b := B, c := C} = M1,
    M2 = maps:remove(a, M1),
    {A, B, C, map_size(M1), maps:is_key(a, M2), maps:get(c, M2), maps:get(missing, M2, fallback)}.

test_bit_syntax() ->
    Bin = <<1:4, 2:4, 256:16/big, 16#0102:16/little, "hi"/utf8>>,
    <<A:4, B:4, C:16/big, D:16/little, Rest/binary>> = Bin,
    U = <<"A", 16#03BB/utf8>>,
    <<C1/utf8, C2/utf8>> = U,
    {A, B, C, D, Rest, byte_size(Bin), bit_size(Bin), C1, C2}.

test_closures() ->
    Adder = fun(Base) -> fun(X) -> Base + X end end,
    Add10 = Adder(10),
    Add20 = Adder(20),
    Local = fun fact/2,
    Ext = fun phase_b_suite:test_order/0,
    Res1 = Add10(5) + Add20(7),
    Res2 = Local(6, 1),
    Res3 = length(Ext()),
    {Res1, Res2, Res3}.

test_tail_rec() ->
    loop_down(5000, 0).

loop_down(0, Acc) -> Acc;
loop_down(N, Acc) -> loop_down(N - 1, Acc + 1).

test_exceptions() ->
    R1 = try
        throw(my_val)
    catch
        throw:V -> {caught_throw, V}
    end,
    R2 = try
        error(boom)
    catch
        error:Reason -> {caught_error, Reason}
    end,
    R3 = try
        1 div 0
    catch
        error:badarith -> caught_badarith
    end,
    R4 = try
        exit(bye)
    catch
        exit:E -> {caught_exit, E}
    end,
    R5 = (catch (10 + 5)),
    R6 = (catch throw(legacy)),
    {R1, R2, R3, R4, R5, R6}.

test_proc_mailbox() ->
    Self = self(),
    Child = spawn(fun() ->
        receive
            {ping, From, N} -> From ! {pong, N * 2}
        end
    end),
    Self ! {noise, 1},
    Child ! {ping, Self, 21},
    Self ! {noise, 2},
    Pong = receive
        {pong, Val} -> Val
    end,
    N1 = receive {noise, X} -> X end,
    N2 = receive {noise, Y} -> Y end,
    Tmo = receive
        never_arrives -> bad
    after 0 ->
        timed_out
    end,
    {Pong, N1, N2, Tmo}.

test_links_monitors() ->
    Self = self(),
    {Pid, Ref} = spawn_monitor(fun() ->
        receive go -> exit(custom_reason) end
    end),
    Pid ! go,
    MonRes = receive
        {'DOWN', Ref, process, Pid, Reason} -> {down, Reason}
    end,
    OldTrap = process_flag(trap_exit, true),
    LPid = spawn_link(fun() -> exit(linked_bye) end),
    LinkRes = receive
        {'EXIT', LPid, LReason} -> {linked_exit, LReason}
    end,
    process_flag(trap_exit, OldTrap),
    Self ! ok,
    ok = receive ok -> ok end,
    {MonRes, LinkRes}.

test_pdict_reg() ->
    Old1 = put(k1, v1),
    Old2 = put(k1, v2),
    Got = get(k1),
    Erased = erase(k1),
    After = get(k1),
    true = register(my_test_proc, self()),
    W1 = (whereis(my_test_proc) =:= self()),
    true = unregister(my_test_proc),
    W2 = whereis(my_test_proc),
    {Old1, Old2, Got, Erased, After, W1, W2}.

test_ets() ->
    T = ets:new(my_tab, [set, named_table]),
    true = ets:insert(my_tab, {a, 1}),
    true = ets:insert(my_tab, {b, 2}),
    true = ets:insert(my_tab, {a, 10}),
    InsNew1 = ets:insert_new(my_tab, {a, 99}),
    InsNew2 = ets:insert_new(my_tab, {c, 3}),
    L1 = ets:lookup(my_tab, a),
    L2 = ets:lookup(my_tab, missing),
    true = ets:delete(my_tab, b),
    L3 = ets:lookup(my_tab, b),
    true = ets:delete(T),
    {InsNew1, InsNew2, L1, L2, L3}.

test_all() ->
    {
        test_arith(),
        test_bigint(),
        test_float(),
        test_order(),
        test_lists(),
        test_tuples_records(),
        test_maps(),
        test_bit_syntax(),
        test_closures(),
        test_tail_rec(),
        test_exceptions(),
        test_proc_mailbox(),
        test_links_monitors(),
        test_pdict_reg(),
        test_ets()
    }.
