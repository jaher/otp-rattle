-module(phase_d_suite).
-export([
    test_preemption_fairness/0,
    test_timers/0,
    test_concurrency_scale/0,
    test_ets_advanced/0,
    test_ets_owner_reclaim/0,
    test_process_info/0,
    test_all/0
]).

%% Verify that a long-running compute loop yields via reduction budget so a
%% concurrent worker makes progress and finishes cleanly.
test_preemption_fairness() ->
    Self = self(),
    W1 = spawn(fun() ->
        S = busy_sum(2000, 0),
        Self ! {w1, S}
    end),
    W2 = spawn(fun() ->
        S = busy_sum(500, 0),
        Self ! {w2, S}
    end),
    _ = {W1, W2},
    R1 = receive {w1, V1} -> V1 end,
    R2 = receive {w2, V2} -> V2 end,
    {R1, R2}.

busy_sum(0, Acc) -> Acc;
busy_sum(N, Acc) -> busy_sum(N - 1, Acc + N).

%% Verify start_timer/3, send_after/3, cancel_timer/1, and receive ... after Ms.
test_timers() ->
    Self = self(),
    T1 = erlang:start_timer(5, Self, tick_a),
    T2 = erlang:send_after(10, Self, plain_b),
    T3 = erlang:start_timer(50, Self, never_fires),
    CancelRes = erlang:cancel_timer(T3),
    GotA = receive {timeout, T1, M1} -> M1 end,
    GotB = receive plain_b -> got_b end,
    _ = T2,
    AfterRes = receive
        {timeout, T3, _} -> leaked
    after 2 ->
        clean_timeout
    end,
    {is_integer(CancelRes), GotA, GotB, AfterRes}.

%% Spawn a ring of 25 processes passing a token around 3 laps + monitor all exits.
test_concurrency_scale() ->
    Self = self(),
    First = build_ring(25, Self),
    First ! {token, 3, 0},
    FinalCount = ring_coord(3, First, 0),
    %% Spawn 20 monitored workers and collect all 20 DOWN signals.
    Mons = [spawn_monitor(fun() -> exit({done, I}) end) || I <- lists:seq(1, 20)],
    Downs = lists:sort([
        receive {'DOWN', Ref, process, Pid, {done, K}} -> K end
        || {Pid, Ref} <- Mons
    ]),
    {FinalCount, length(Downs), hd(Downs), lists:last(Downs)}.

build_ring(0, Next) -> Next;
build_ring(N, Next) ->
    Pid = spawn(fun() -> ring_node(Next) end),
    build_ring(N - 1, Pid).

ring_node(Next) ->
    receive
        {token, Laps, Cnt} ->
            Next ! {token, Laps, Cnt + 1},
            ring_node(Next);
        stop ->
            Next ! stop
    end.

ring_coord(0, First, Cnt) ->
    First ! stop,
    receive stop -> Cnt end;
ring_coord(Laps, First, _Cnt) ->
    receive
        {token, Laps, C} ->
            if Laps > 1 ->
                First ! {token, Laps - 1, C},
                ring_coord(Laps - 1, First, C);
               true ->
                ring_coord(0, First, C)
            end
    end.

%% Verify ordered_set, bag, duplicate_bag, update_counter, update_element,
%% lookup_element, first/next, select, select_delete, match_object.
test_ets_advanced() ->
    TOrd = ets:new(ord_tab, [ordered_set]),
    ets:insert(TOrd, [{30, c}, {10, a}, {20, b}]),
    K1 = ets:first(TOrd),
    K2 = ets:next(TOrd, K1),
    K3 = ets:next(TOrd, K2),
    K4 = ets:next(TOrd, K3),
    Val20 = ets:lookup_element(TOrd, 20, 2),
    ets:update_element(TOrd, 20, {2, bb}),
    Val20New = ets:lookup_element(TOrd, 20, 2),
    Sel = ets:select(TOrd, [{{'$1', '$2'}, [{'>', '$1', 15}], ['$2']}]),
    DelCnt = ets:select_delete(TOrd, [{{'$1', '_'}, [{'<', '$1', 25}], [true]}]),
    RemSize = ets:info(TOrd, size),
    ets:delete(TOrd),

    TCnt = ets:new(cnt_tab, [set]),
    ets:insert(TCnt, {hits, 10}),
    C1 = ets:update_counter(TCnt, hits, 5),
    C2 = ets:update_counter(TCnt, hits, {2, 3}),
    ets:delete(TCnt),

    TBag = ets:new(bag_tab, [bag]),
    ets:insert(TBag, [{k, 1}, {k, 2}, {k, 1}]),
    BagVals = lists:sort(ets:lookup_element(TBag, k, 2)),
    ets:delete(TBag),
    {K1, K2, K3, K4, Val20, Val20New, Sel, DelCnt, RemSize, C1, C2, BagVals}.

%% Verify PROVED BeamSched.antt invariant: when ETS owner exits, table is reclaimed.
test_ets_owner_reclaim() ->
    Self = self(),
    {Owner, Ref} = spawn_monitor(fun() ->
        T = ets:new(ephemeral_tab, [set, named_table]),
        ets:insert(T, {x, 1}),
        Self ! {created, ets:info(ephemeral_tab, size)},
        receive die -> ok end
    end),
    CreatedSize = receive {created, Sz} -> Sz end,
    Owner ! die,
    receive {'DOWN', Ref, process, Owner, normal} -> ok end,
    AfterDeath = ets:info(ephemeral_tab, size),
    {CreatedSize, AfterDeath}.

test_process_info() ->
    Self = self(),
    Self ! msg_probe,
    {message_queue_len, QLen} = erlang:process_info(Self, message_queue_len),
    W = spawn(fun() ->
        {trap_exit, T0} = erlang:process_info(self(), trap_exit),
        process_flag(trap_exit, true),
        {trap_exit, T1} = erlang:process_info(self(), trap_exit),
        Self ! {trap_check, T0, T1}
    end),
    {Trap0, Trap1} = receive {trap_check, A, B} -> {A, B} end,
    _ = W,
    msg_probe = receive msg_probe -> msg_probe end,
    {message_queue_len, QLenAfter} = erlang:process_info(Self, message_queue_len),
    Procs = erlang:processes(),
    {QLen, Trap0, Trap1, QLenAfter, lists:member(Self, Procs)}.

test_all() ->
    {
        test_preemption_fairness(),
        test_timers(),
        test_concurrency_scale(),
        test_ets_advanced(),
        test_ets_owner_reclaim(),
        test_process_info()
    }.
