-module(phase_i_dist_harness).
-behaviour(wa_raft_distribution).

-include_lib("wa_raft/include/wa_raft.hrl").
-include_lib("wa_raft/include/wa_raft_rpc.hrl").

-export([
    cast/3,
    start_router/0,
    stop_router/1,
    get_stats/1
]).

cast({DestName, DestNode} = DestAddr, _Identifier, Message) ->
    case DestNode =:= node() of
        true ->
            wa_raft_distribution:cast(DestAddr, _Identifier, Message);
        false ->
            case whereis(phase_i_dist_router) of
                Pid when is_pid(Pid) ->
                    Pid ! {outbound_rpc, DestName, DestNode, Message},
                    ok;
                undefined ->
                    {error, noconnect}
            end
    end.

start_router() ->
    Pid = spawn_link(fun() ->
        register(phase_i_dist_router, self()),
        router_loop(#{
            rv_peers => [],
            ae_count => 0,
            handover_to => undefined
        })
    end),
    wait_reg(phase_i_dist_router, 50),
    Pid.

stop_router(Pid) ->
    Pid ! stop,
    ok.

get_stats(Pid) ->
    Ref = make_ref(),
    Pid ! {get_stats, self(), Ref},
    receive {Ref, Stats} -> Stats after 1000 -> timeout end.

wait_reg(Name, N) when N > 0 ->
    case whereis(Name) of
        undefined -> receive after 5 -> wait_reg(Name, N - 1) end;
        _ -> ok
    end;
wait_reg(_, 0) -> ok.

router_loop(State) ->
    receive
        {outbound_rpc, DestName, DestNode, ?RAFT_NAMED_RPC(?REQUEST_PRE_VOTE, Term, SenderName, _SenderNode, {Ref})} ->
            case DestNode of
                'peer2@local' ->
                    Reply = ?RAFT_NAMED_RPC(?PRE_VOTE, Term, DestName, DestNode, {Ref, true, 1, 1}),
                    gen_statem:cast(SenderName, Reply);
                _ ->
                    ok
            end,
            router_loop(State);
        {outbound_rpc, DestName, DestNode, ?RAFT_NAMED_RPC(?REQUEST_VOTE, Term, SenderName, _SenderNode, {_EType, _LLI, _LLT, CandMTime})} ->
            Peers0 = maps:get(rv_peers, State),
            Peers1 = lists:usort([DestNode | Peers0]),
            %% Simulate peer2@local granting vote (giving candidate 2/3 quorum!)
            case DestNode of
                'peer2@local' ->
                    Reply = ?RAFT_NAMED_RPC(?VOTE, Term, DestName, DestNode, {true, CandMTime}),
                    gen_statem:cast(SenderName, Reply);
                _ ->
                    ok
            end,
            router_loop(State#{rv_peers => Peers1});
        {outbound_rpc, DestName, DestNode, ?RAFT_NAMED_RPC(?APPEND_ENTRIES, Term, SenderName, _SenderNode, {PrevIdx, _PrevTerm, Entries, _CommitIdx, _TrimIdx, LeaderMTime})} ->
            NewMatch = PrevIdx + length(Entries),
            AECount = maps:get(ae_count, State) + 1,
            %% Simulate peer2@local acknowledging replication (giving leader 2/3 commit & read quorum!)
            case DestNode of
                'peer2@local' ->
                    Reply = ?RAFT_NAMED_RPC(?APPEND_ENTRIES_RESPONSE, Term, DestName, DestNode, {PrevIdx, true, NewMatch, NewMatch, LeaderMTime}),
                    gen_statem:cast(SenderName, Reply);
                _ ->
                    ok
            end,
            router_loop(State#{ae_count => AECount});
        {outbound_rpc, _DestName, DestNode, ?RAFT_NAMED_RPC(?HANDOVER, _Term, _SenderName, _SenderNode, _Payload)} ->
            router_loop(State#{handover_to => DestNode});
        {outbound_rpc, _DestName, _DestNode, _Other} ->
            router_loop(State);
        {get_stats, Caller, Ref} ->
            Caller ! {Ref, State},
            router_loop(State);
        stop ->
            try unregister(phase_i_dist_router) catch _:_ -> ok end,
            ok
    end.
