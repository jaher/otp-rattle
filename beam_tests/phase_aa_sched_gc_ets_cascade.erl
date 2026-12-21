-module(phase_aa_sched_gc_ets_cascade).
%% Phase AA: 100-Process Link/trap_exit Cascade + 96-Worker 4-ETS-Type + 3x Cheney GC Stress
%% + Cooperative Reduction Preemption Fairness.
%% Runs with ZERO OTP .beam (NO-OTP-BEAM) and diffs =:= real Erlang/OTP 29.2.
-export([
    test_100_proc_link_cascade/0,
    test_96_worker_4ets_3gc_stress/0,
    test_reduction_preemption_fairness/0,
    run_all/0
]).

run_all() ->
    {test_100_proc_link_cascade(),
     test_96_worker_4ets_3gc_stress(),
     test_reduction_preemption_fairness()}.

%% ── 1. 10 chains x 10 linked processes (100 processes) with trap_exit roots ─

spawn_chain(1, Parent) ->
    spawn_link(fun() ->
        Parent ! {leaf_ready, self()},
        receive stop -> ok end
    end);
spawn_chain(N, Parent) ->
    spawn_link(fun() ->
        _Child = spawn_chain(N - 1, Parent),
        receive stop -> ok end
    end).

test_100_proc_link_cascade() ->
    Self = self(),
    Roots = [spawn(fun() ->
        process_flag(trap_exit, true),
        Head = spawn_chain(10, self()),
        Leaf = receive {leaf_ready, L} -> L after 5000 -> error(leaf_tmo) end,
        Self ! {chain_ready, I, self(), Leaf},
        ExitR = receive {'EXIT', Head, Reason} -> Reason after 5000 -> exit_tmo end,
        Self ! {chain_done, I, ExitR}
    end) || I <- lists:seq(1, 10)],
    Leaves = [receive {chain_ready, I, _R, L} -> {I, L} after 5000 -> error(ready_tmo) end || I <- lists:seq(1, 10)],
    %% Kill every leaf with different reasons: even -> custom_boom, odd -> kill (propagates as killed!)
    lists:foreach(fun({I, Leaf}) ->
        case I rem 2 of
            0 -> exit(Leaf, {custom_boom, I});
            1 -> exit(Leaf, kill)
        end
    end, Leaves),
    Results = [receive {chain_done, I, R} -> {I, R} after 5000 -> {I, tmo} end || I <- lists:seq(1, 10)],
    _ = Roots,
    Results.

%% ── 2. 96 concurrent workers across all 4 ETS types + 3x forced Cheney GC ──

test_96_worker_4ets_3gc_stress() ->
    TSet = ets:new(paa_set, [set, public]),
    TOrd = ets:new(paa_ord, [ordered_set, public]),
    TBag = ets:new(paa_bag, [bag, public]),
    TDup = ets:new(paa_dup, [duplicate_bag, public]),
    Self = self(),
    N = 96,
    _Pids = [spawn_link(fun() ->
        %% Allocate rich heap graph that must survive 3 forced Cheney GC cycles
        Big = (1 bsl 200) + W * 17,
        EmojiBin = <<16#1F680/utf16-big, 16#1F680/utf16-little, W:11>>,
        FMap = #{0.0 => p0, -0.0 => n0, W => {Big, EmojiBin}},
        Clos = fun(D) -> {Big - D, maps:get(-0.0, FMap), bit_size(EmojiBin)} end,
        true = ets:insert_new(TSet, {W, W * 2, 0}),
        false = ets:insert_new(TSet, {W, 999, 999}),
        true = ets:update_element(TSet, W, {2, W * 3}),
        _ = ets:update_counter(TSet, wrap_ctr, {2, 1, 9, 0}, {wrap_ctr, 0}),
        true = ets:insert(TOrd, {W * 10, W}),
        %% Bag deduplicates identical tuples; duplicate_bag keeps both!
        true = ets:insert(TBag, {W rem 8, tag_a}),
        true = ets:insert(TBag, {W rem 8, tag_a}),
        true = ets:insert(TDup, {W rem 8, tag_a}),
        true = ets:insert(TDup, {W rem 8, tag_a}),
        %% 3 rounds of garbage churn + forced GC
        lists:foreach(fun(_) ->
            _ = [lists:seq(1, 30) || _ <- lists:seq(1, 6)],
            true = erlang:garbage_collect()
        end, [1, 2, 3]),
        {GotBig, GotN0, GotBits} = Clos(5),
        Ok = (GotBig =:= Big - 5) andalso (GotN0 =:= n0) andalso (GotBits =:= 75)
             andalso (maps:get(0.0, FMap) =:= p0),
        Self ! {w96, W, Ok}
    end) || W <- lists:seq(1, N)],
    AllOk = lists:all(fun(W) -> receive {w96, W, B} -> B after 15000 -> false end end, lists:seq(1, N)),
    %% Verify exact ETS invariants across all 4 table types
    SetSz = ets:info(TSet, size),
    [{wrap_ctr, WrapVal}] = ets:lookup(TSet, wrap_ctr),
    [{48, V48, 0}] = ets:lookup(TSet, 48),
    OrdRev = lists:sublist(ets:select_reverse(TOrd, [{{'$1', '$2'}, [{'>=', '$1', 900}], ['$2']}]), 5),
    BagSz = ets:info(TBag, size),
    DupSz = ets:info(TDup, size),
    true = ets:match_delete(TOrd, {'_', 1}),
    OrdAfterDel = ets:info(TOrd, size),
    true = ets:delete(TSet),
    true = ets:delete(TOrd),
    true = ets:delete(TBag),
    true = ets:delete(TDup),
    {AllOk, SetSz, WrapVal, V48, OrdRev, BagSz, DupSz, OrdAfterDel}.

%% ── 3. Cooperative reduction preemption fairness ────────────────────────────

spin(0, Acc) -> Acc;
spin(N, Acc) -> spin(N - 1, (Acc * 3 + 1) rem 1000003).

test_reduction_preemption_fairness() ->
    Self = self(),
    Spinners = [spawn_link(fun() ->
        R = spin(4000, I),
        Self ! {spin_done, I, R}
    end) || I <- lists:seq(1, 8)],
    Pingers = [spawn_link(fun() ->
        Peer = spawn_link(fun() ->
            lists:foreach(fun(_) ->
                receive {ping, From, K} -> From ! {pong, K * 2} end
            end, lists:seq(1, 20))
        end),
        Sum = lists:foldl(fun(K, Acc) ->
            Peer ! {ping, self(), K},
            receive {pong, V} -> Acc + V end
        end, 0, lists:seq(1, 20)),
        Self ! {ping_done, I, Sum}
    end) || I <- lists:seq(1, 8)],
    _ = {Spinners, Pingers},
    SpinOk = length([receive {spin_done, I, R} -> R after 15000 -> tmo end || I <- lists:seq(1, 8)]),
    PingSums = lists:usort([receive {ping_done, I, S} -> S after 15000 -> tmo end || I <- lists:seq(1, 8)]),
    {SpinOk, PingSums}.
