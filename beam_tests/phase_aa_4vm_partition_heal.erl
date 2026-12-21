-module(phase_aa_4vm_partition_heal).
%% Phase AA: Live 4-VM Multi-Node Mesh (paa1, paa2, paa3, paa4) + Simultaneous 2-Node Partition
%% (paa1 -/- {paa2, paa3} while paa1 <-> paa4 <-> paa3 bridge survives!) + Live Heal/Reconnect
%% + Dual OS SIGKILL (kill -9) of paa2 & paa3 Observed by Surviving paa1 & paa4!
%% Compiles purely in Rattle (ZERO erlc, ZERO OTP .beam) and diffs =:= 4-VM OTP 29.2!
-behaviour(gen_server).
-export([coordinator/0, peer_node/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

init(NodeTag) ->
    process_flag(trap_exit, true),
    Tab = ets:new(paa_tab, [ordered_set, private]),
    {ok, #{node => NodeTag, os_pid => os:getpid(), tab => Tab, seq => 0, fifo => true, seen_down => []}}.

handle_call(who, _From, S = #{node := N, os_pid := Os}) ->
    {reply, {N, self(), Os}, S};
handle_call({ping_peer, Other}, _From, S) ->
    {reply, net_adm:ping(Other), S};
handle_call(mon_nodes, _From, S) ->
    ok = net_kernel:monitor_nodes(true),
    {reply, ok, S};
handle_call({bridge_call, Other, Req}, _From, S) ->
    Res = gen_server:call({paa_srv, Other}, Req, 5000),
    {reply, Res, S};
handle_call({put_ets, K, V}, _From, S = #{tab := Tab}) ->
    true = ets:insert(Tab, {K, V}),
    true = erlang:garbage_collect(),
    {reply, {ok, ets:info(Tab, size)}, S};
handle_call(stats, _From, S = #{node := N, tab := Tab, seq := Seq, fifo := Fifo, seen_down := Down}) ->
    {reply, {N, Seq, Fifo, ets:info(Tab, size), lists:usort(Down)}, S};
handle_call(reset_seq, _From, S) ->
    {reply, ok, S#{seq => 0, fifo => true}};
handle_call(stop_srv, _From, S) ->
    {stop, normal, stopped, S}.

handle_cast({seq, I, V}, S = #{seq := L, fifo := F}) ->
    Ok1 = F andalso (I =:= L + 1) andalso (V =:= I * 19 + 5),
    {noreply, S#{seq => I, fifo => Ok1}}.

handle_info({nodedown, Peer}, S = #{seen_down := Down}) ->
    {noreply, S#{seen_down => [Peer | Down]}};
handle_info(_Other, S) ->
    {noreply, S}.

terminate(_Reason, _S) ->
    ok.

peer_node() ->
    {ok, Pid} = gen_server:start({local, paa_srv}, ?MODULE, node(), []),
    MRef = monitor(process, Pid),
    receive {'DOWN', MRef, process, Pid, _} -> ok after 60000 -> ok end.

wait_ping(_Node, 0) -> pang;
wait_ping(Node, N) ->
    case net_adm:ping(Node) of
        pong -> pong;
        pang -> timer:sleep(50), wait_ping(Node, N - 1)
    end.

call_retry(_T, _R, 0) -> error(retry_exhausted);
call_retry(T, R, N) ->
    try gen_server:call(T, R, 2000)
    catch _:_ -> timer:sleep(100), call_retry(T, R, N - 1)
    end.

wait_msg(Pat) ->
    receive Pat -> Pat after 12000 -> {timeout_waiting, Pat} end.

wait_peer_down(_Node, _Target, 0) -> not_seen;
wait_peer_down(Node, Target, N) ->
    {_, _, _, _, Downs} = gen_server:call({paa_srv, Node}, stats, 5000),
    case lists:member(Target, Downs) of
        true -> seen_ok;
        false -> timer:sleep(100), wait_peer_down(Node, Target, N - 1)
    end.

coordinator() ->
    N2 = 'paa2@127.0.0.1',
    N3 = 'paa3@127.0.0.1',
    N4 = 'paa4@127.0.0.1',
    ok = net_kernel:monitor_nodes(true),
    pong = wait_ping(N2, 200),
    pong = wait_ping(N3, 200),
    pong = wait_ping(N4, 200),
    Up2 = wait_msg({nodeup, N2}),
    Up3 = wait_msg({nodeup, N3}),
    Up4 = wait_msg({nodeup, N4}),

    {N2, P2, Os2} = call_retry({paa_srv, N2}, who, 40),
    {N3, P3, Os3} = call_retry({paa_srv, N3}, who, 40),
    {N4, _P4, _Os4} = call_retry({paa_srv, N4}, who, 40),

    %% Establish paa4 <-> paa3 bridge and node monitoring on paa4
    ok = gen_server:call({paa_srv, N4}, mon_nodes, 5000),
    pong = gen_server:call({paa_srv, N4}, {ping_peer, N3}, 5000),
    {ok, 1} = gen_server:call({paa_srv, N4}, {bridge_call, N3, {put_ets, bridge_init, 1}}, 5000),

    %% Monitors + remote trap_exit link watchers on BOTH P2 and P3
    M2 = monitor(process, P2),
    M3 = monitor(process, P3),
    Parent = self(),
    lists:foreach(fun({Tag, TargetPid}) ->
        spawn(fun() ->
            process_flag(trap_exit, true),
            link(TargetPid),
            Parent ! {lw_ready, Tag},
            R = receive {'EXIT', TargetPid, Why} -> Why after 12000 -> lw_tmo end,
            Parent ! {lw_exit, Tag, R}
        end),
        receive {lw_ready, Tag} -> ok after 5000 -> error(lw_ready_tmo) end
    end, [{p2, P2}, {p3, P3}]),

    %% Baseline 30-cast FIFO storm + ETS writes across all 3 remote peers
    lists:foreach(fun(I) ->
        gen_server:cast({paa_srv, N2}, {seq, I, I * 19 + 5}),
        gen_server:cast({paa_srv, N3}, {seq, I, I * 19 + 5}),
        gen_server:cast({paa_srv, N4}, {seq, I, I * 19 + 5})
    end, lists:seq(1, 30)),
    {ok, 1} = gen_server:call({paa_srv, N2}, {put_ets, pre, 2}, 5000),
    {ok, 2} = gen_server:call({paa_srv, N3}, {put_ets, pre, 3}, 5000),
    {ok, 1} = gen_server:call({paa_srv, N4}, {put_ets, pre, 4}, 5000),

    %% Simultaneous 2-node partition: paa1 disconnects BOTH paa2 AND paa3!
    true = erlang:disconnect_node(N2),
    true = erlang:disconnect_node(N3),
    Nd2 = wait_msg({nodedown, N2}),
    Nd3 = wait_msg({nodedown, N3}),
    Mon2 = receive {'DOWN', M2, process, P2, R2} -> R2 after 10000 -> m2_tmo end,
    Mon3 = receive {'DOWN', M3, process, P3, R3} -> R3 after 10000 -> m3_tmo end,
    Lw2 = receive {lw_exit, p2, E2} -> E2 after 10000 -> lw2_tmo end,
    Lw3 = receive {lw_exit, p3, E3} -> E3 after 10000 -> lw3_tmo end,

    %% During partition, verify paa4 STILL reaches paa3 across the surviving bridge!
    {ok, 3} = gen_server:call({paa_srv, N4}, {bridge_call, N3, {put_ets, during_part, 33}}, 5000),

    %% Live heal/reconnect BOTH paa2 and paa3 -> verify ETS preserved + 20 post-heal casts!
    pong = wait_ping(N2, 100),
    pong = wait_ping(N3, 100),
    Heal2 = wait_msg({nodeup, N2}),
    Heal3 = wait_msg({nodeup, N3}),
    ok = call_retry({paa_srv, N2}, reset_seq, 20),
    ok = call_retry({paa_srv, N3}, reset_seq, 20),
    lists:foreach(fun(I) ->
        gen_server:cast({paa_srv, N2}, {seq, I, I * 19 + 5}),
        gen_server:cast({paa_srv, N3}, {seq, I, I * 19 + 5})
    end, lists:seq(1, 20)),
    St2Heal = gen_server:call({paa_srv, N2}, stats, 5000),
    St3Heal = gen_server:call({paa_srv, N3}, stats, 5000),

    %% Dual real OS SIGKILL (kill -9) of BOTH paa2 AND paa3!
    M2b = monitor(process, P2),
    M3b = monitor(process, P3),
    KillFile = os:getenv("PHASE_AA_KILL_FILE"),
    ok = file:write_file(KillFile, Os2 ++ "\n" ++ Os3 ++ "\n"),
    Nd2K = wait_msg({nodedown, N2}),
    Nd3K = wait_msg({nodedown, N3}),
    Mon2K = receive {'DOWN', M2b, process, P2, R2k} -> R2k after 15000 -> m2k_tmo end,
    Mon3K = receive {'DOWN', M3b, process, P3, R3k} -> R3k after 15000 -> m3k_tmo end,
    Paa4SawN3Down = wait_peer_down(N4, N3, 80),

    %% Surviving paa4 still responds cleanly!
    {ok, 2} = gen_server:call({paa_srv, N4}, {put_ets, post_dual_kill, 44}, 5000),
    St4Final = gen_server:call({paa_srv, N4}, stats, 5000),
    stopped = gen_server:call({paa_srv, N4}, stop_srv, 5000),
    ok = net_kernel:monitor_nodes(false),

    {Up2, Up3, Up4,
     {Nd2, Nd3, Mon2, Mon3, Lw2, Lw3},
     {Heal2, Heal3, St2Heal, St3Heal},
     {Nd2K, Nd3K, Mon2K, Mon3K, Paa4SawN3Down, St4Final}}.
