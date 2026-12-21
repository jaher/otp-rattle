-module(phase_z_sched_gc_ets_stress).
%% Phase Z: Heavy Concurrency + erlang:hibernate/3 Wakeup Storm + 64-Worker ETS ordered_set
%% Range Select/Delete/Take/Counter + Multi-Cycle Cheney GC + Timer Race Stress.
%% Runs with ZERO OTP .beam and diffs =:= real Erlang/OTP 29.2.
-export([
    test_hibernate_wakeup_storm/0,
    test_64_worker_ets_ordered_gc_stress/0,
    test_timer_cancel_and_selective_order/0,
    run_all/0
]).
-export([hib_loop/2]).

run_all() ->
    {test_hibernate_wakeup_storm(),
     test_64_worker_ets_ordered_gc_stress(),
     test_timer_cancel_and_selective_order()}.

%% ── 1. 16 hibernating workers woken concurrently by 10 messages each ────────

hib_loop(Parent, Acc) ->
    receive
        {add, N} ->
            erlang:hibernate(?MODULE, hib_loop, [Parent, Acc + N]);
        done ->
            Parent ! {hib_done, self(), Acc}
    end.

test_hibernate_wakeup_storm() ->
    Self = self(),
    Workers = [spawn(fun() -> erlang:hibernate(?MODULE, hib_loop, [Self, 0]) end) || _ <- lists:seq(1, 16)],
    lists:foreach(fun(I) ->
        lists:foreach(fun(W) -> W ! {add, I} end, Workers)
    end, lists:seq(1, 10)),
    lists:foreach(fun(W) -> W ! done end, Workers),
    Sums = [receive {hib_done, W, S} -> S after 5000 -> timeout end || W <- Workers],
    {length(Sums), lists:usort(Sums)}.

%% ── 2. 64 concurrent workers + ordered_set ETS + multi-cycle Cheney GC ──────

test_64_worker_ets_ordered_gc_stress() ->
    Tab = ets:new(pz_ord_tab, [ordered_set, public]),
    Ctr = ets:new(pz_ctr_tab, [set, public]),
    true = ets:insert(Ctr, {ops, 0}),
    Self = self(),
    NWorkers = 64,
    Pids = [spawn_link(fun() ->
        %% Build live heap structures that must survive forced GC
        Big = (1 bsl 140) + W,
        Map = #{0.0 => pos, -0.0 => neg, W => <<W:12, (W * 3):5>>},
        Clos = fun(K) -> Big + K end,
        %% Insert 8 keys per worker into ordered_set
        lists:foreach(fun(J) ->
            Key = W * 100 + J,
            true = ets:insert(Tab, {Key, W, J * J}),
            _ = ets:update_counter(Ctr, ops, 1)
        end, lists:seq(1, 8)),
        %% Churn garbage + force GC twice
        _ = [lists:reverse(lists:seq(1, 40)) || _ <- lists:seq(1, 10)],
        true = erlang:garbage_collect(),
        %% Delete odd J keys for even workers using select_delete / take
        case W rem 2 of
            0 ->
                [{_, W, 1}] = ets:take(Tab, W * 100 + 1),
                DelN = ets:select_delete(Tab, [{{'$1', W, '$2'}, [{'>=', '$1', W * 100 + 6}], [true]}]),
                true = (DelN =:= 3);
            1 ->
                ok
        end,
        true = erlang:garbage_collect(self()),
        %% Verify GC preserved Big, Map (-0.0 vs 0.0), bitstring, closure
        OkBig = (Clos(7) =:= ((1 bsl 140) + W + 7)),
        OkMap = (maps:get(0.0, Map) =:= pos) andalso (maps:get(-0.0, Map) =:= neg)
                andalso (bit_size(maps:get(W, Map)) =:= 17),
        Self ! {w_done, W, OkBig andalso OkMap}
    end) || W <- lists:seq(1, NWorkers)],
    OkFlags = [receive {w_done, W, Ok} -> Ok after 10000 -> false end || W <- lists:seq(1, NWorkers)],
    _ = Pids,
    %% Safe-fixtable + ordered_set range select + first/last check
    true = ets:safe_fixtable(Tab, true),
    TotalRemaining = ets:info(Tab, size),
    [{ops, TotalOps}] = ets:lookup(Ctr, ops),
    FirstK = ets:first(Tab),
    LastK = ets:last(Tab),
    RangeCount = length(ets:select(Tab, [{{'$1', '_', '_'}, [{'>=', '$1', 1000}, {'=<', '$1', 2000}], ['$1']}])),
    true = ets:safe_fixtable(Tab, false),
    true = ets:delete(Tab),
    true = ets:delete(Ctr),
    %% Expected: 32 even workers keep 4 keys each (128), 32 odd workers keep 8 keys each (256) => 384
    {lists:all(fun(B) -> B end, OkFlags), TotalOps, TotalRemaining, FirstK, LastK, RangeCount}.

%% ── 3. Timers (send_after / cancel_timer / start_timer) + selective FIFO ────

test_timer_cancel_and_selective_order() ->
    Self = self(),
    %% Schedule 20 long timers and cancel all of them
    TRefs = [erlang:send_after(60000, Self, {should_not_fire, I}) || I <- lists:seq(1, 20)],
    CancOk = lists:all(fun(R) ->
        Rem = erlang:cancel_timer(R),
        is_integer(Rem) andalso Rem >= 0
    end, TRefs),
    %% Fire 5 short timers and verify all arrive
    STs = [erlang:start_timer(10 + I * 5, Self, {fired, I}) || I <- lists:seq(1, 5)],
    Got = lists:sort([receive {timeout, R, {fired, I}} -> I after 5000 -> tmo end || {R, I} <- lists:zip(STs, lists:seq(1, 5))]),
    %% Verify cancelled timers didn't sneak into mailbox
    NoGhost = receive {should_not_fire, _} -> ghost after 20 -> clean end,
    {CancOk, Got, NoGhost}.
