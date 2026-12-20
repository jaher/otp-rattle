-module(phase_x_sched_gc_ets).
%% Phase X: Heavy Scheduler Fairness, Cheney GC Survival, and Multi-Worker ETS Stress.
%% Runs identically on NO-OTP-BEAM Rattle BEAM and stock OTP 29.2 (=:=).
-export([
    test_ets_48_workers_all_types/0,
    test_gc_deep_live_graph_survival/0,
    test_scheduler_preemption_and_signals/0
]).

%% 1. 48 concurrent workers hammering set, ordered_set, bag, duplicate_bag ETS tables
test_ets_48_workers_all_types() ->
    Parent = self(),
    TSet = ets:new(px_set, [set, public]),
    TOrd = ets:new(px_ord, [ordered_set, public]),
    TBag = ets:new(px_bag, [bag, public]),
    TDup = ets:new(px_dup, [duplicate_bag, public]),
    ets:insert(TSet, {counter, 0}),

    Workers = 48,
    Pids = [spawn_monitor(fun() ->
        ets:insert(TSet, {W, W * W}),
        _ = ets:update_counter(TSet, counter, {2, W}),
        ets:insert(TOrd, {W, W * 10}),
        ets:insert(TBag, {W rem 6, W rem 12}),
        ets:insert(TDup, {W rem 4, W rem 3}),
        %% Update element on own key
        true = ets:update_element(TSet, W, {2, W * W + 1}),
        Parent ! {w_done, W}
    end) || W <- lists:seq(1, Workers)],

    DoneCount = length([receive {w_done, W} -> W end || W <- lists:seq(1, Workers)]),
    Downs = [receive {'DOWN', Ref, process, P, R} -> R end || {P, Ref} <- Pids],
    AllNormal = lists:all(fun(R) -> R =:= normal end, Downs),

    %% Verify deterministic aggregates + safe_fixtable + select + select_reverse + select_delete + take + delete_object
    [{counter, CntSum}] = ets:lookup(TSet, counter),
    Taken = ets:take(TSet, 24),
    true = ets:safe_fixtable(TOrd, true),
    Top5 = ets:select(TOrd, [{{'$1', '$2'}, [{'>', '$1', 43}], [{{'$1', '$2'}}]}]),
    Top5Rev = ets:select_reverse(TOrd, [{{'$1', '$2'}, [{'>', '$1', 43}], [{{'$1', '$2'}}]}]),
    true = ets:safe_fixtable(TOrd, false),
    DelCount = ets:select_delete(TOrd, [{{'$1', '_'}, [{'=<', '$1', 10}], [true]}]),
    OrdAfterSz = ets:info(TOrd, size),
    Bag0 = lists:sort(ets:lookup(TBag, 0)),
    Dup0 = lists:sort(ets:lookup(TDup, 0)),
    true = ets:delete_object(TBag, {0, 0}),
    Bag0After = lists:sort(ets:lookup(TBag, 0)),

    ets:delete(TSet), ets:delete(TOrd), ets:delete(TBag), ets:delete(TDup),
    {DoneCount, AllNormal, CntSum, Taken, Top5, Top5Rev, DelCount, OrdAfterSz, Bag0, Bag0After, length(Dup0)}.

%% 2. Multi-cycle Cheney GC survival stress preserving complex live terms
test_gc_deep_live_graph_survival() ->
    Big1 = (1 bsl 190) + 12345678901234567890,
    Big2 = -((1 bsl 175) + 98765432109876543210),
    BaseBin = <<"0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz">>,
    SubBin = binary:part(BaseBin, 10, 26),
    BitStr = <<16#ABC:12, 5:3>>,
    LiveMap = #{
        big => {Big1, Big2},
        0.0 => pos_zero_val,
        -0.0 => neg_zero_val,
        sub => SubBin,
        bits => BitStr,
        nested => [#{k => {a, b, c}}, {tuple, <<1, 2, 3>>}]
    },
    LiveClo = fun(K) -> maps:get(K, LiveMap) end,

    %% 250 churn iterations + explicit garbage_collect/0 every 25 rounds
    ChurnSum = gc_churn_rounds(250, 0),
    true = erlang:garbage_collect(),
    true = erlang:garbage_collect(self()),

    %% Verify EVERY preserved object is bit-for-bit intact after heavy GC!
    Check1 = (LiveClo(big) =:= {Big1, Big2}),
    Check2 = (LiveClo(0.0) =:= pos_zero_val),
    Check3 = (LiveClo(-0.0) =:= neg_zero_val),
    Check4 = (LiveClo(sub) =:= <<"ABCDEFGHIJKLMNOPQRSTUVWXYZ">>),
    Check5 = (LiveClo(bits) =:= <<16#ABC:12, 5:3>>),
    Check6 = (bit_size(LiveClo(bits)) =:= 15),
    {ChurnSum, Check1, Check2, Check3, Check4, Check5, Check6, map_size(LiveMap)}.

gc_churn_rounds(0, Acc) -> Acc;
gc_churn_rounds(N, Acc) ->
    Garbage = [{I, <<I:32, (I * 7):32>>, #{a => I, b => [I, I + 1]}} || I <- lists:seq(1, 50)],
    case N rem 25 of
        0 -> _ = erlang:garbage_collect();
        _ -> ok
    end,
    gc_churn_rounds(N - 1, Acc + length(Garbage)).

%% 3. Preemptive scheduling fairness, 120-msg selective receive, demonitor(flush), link/unlink/trap_exit
test_scheduler_preemption_and_signals() ->
    Self = self(),
    %% A. 120 out-of-order messages selectively drained in 3 passes
    lists:foreach(fun(I) -> Self ! {px_q, I rem 3, I} end, lists:seq(1, 120)),
    P2 = [receive {px_q, 2, I} -> I end || _ <- lists:seq(1, 40)],
    P0 = [receive {px_q, 0, I} -> I end || _ <- lists:seq(1, 40)],
    P1 = [receive {px_q, 1, I} -> I end || _ <- lists:seq(1, 40)],
    FifoOk = (P0 =:= [I || I <- lists:seq(1, 120), I rem 3 =:= 0]) andalso
             (P1 =:= [I || I <- lists:seq(1, 120), I rem 3 =:= 1]) andalso
             (P2 =:= [I || I <- lists:seq(1, 120), I rem 3 =:= 2]),

    %% B. demonitor(Ref, [flush]) removes already-queued DOWN message
    {DPid, DRef} = spawn_monitor(fun() -> exit(custom_done) end),
    timer:sleep(30),
    true = demonitor(DRef, [flush]),
    FlushedOk = receive {'DOWN', DRef, process, DPid, _} -> leaked after 0 -> clean end,

    %% C. link + unlink + exit(normal) vs link + trap_exit + exit(kill)
    process_flag(trap_exit, true),
    UChild = spawn_link(fun() ->
        receive go_die -> exit(unlinked_boom) end
    end),
    true = unlink(UChild),
    URef = monitor(process, UChild),
    UChild ! go_die,
    UMonRsn = receive {'DOWN', URef, process, UChild, R} -> R after 2000 -> timeout end,
    NoExitAfterUnlink = receive {'EXIT', UChild, _} -> leaked after 20 -> clean end,

    KChild = spawn_link(fun() -> receive never -> ok end end),
    exit(KChild, kill),
    KExit = receive {'EXIT', KChild, KR} -> KR after 2000 -> timeout end,
    process_flag(trap_exit, false),

    {FifoOk, length(P0), length(P1), length(P2), FlushedOk, UMonRsn, NoExitAfterUnlink, KExit}.
