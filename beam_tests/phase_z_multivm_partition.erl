-module(phase_z_multivm_partition).
%% Phase Z: Live 3-VM Full Triangle Mesh (pz1 <-> pz2 <-> pz3), Asymmetric Partition
%% (pz1 -/- pz2 while pz2 <-> pz3 stays live!), Remote link+monitor+nodedown,
%% Live Reconnect (pz1 <-> pz2), ETS/GC Churn, and Real OS SIGKILL (kill -9) of pz2
%% Observed by BOTH pz1 and pz3!
%% Compiles purely in Rattle (ZERO erlc, ZERO OTP .beam) and diffs =:= 3-VM OTP 29.2!
-behaviour(gen_server).
-export([coordinator/0, peer_node/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

init(NodeTag) ->
    process_flag(trap_exit, true),
    Tab = ets:new(pz_node_tab, [ordered_set, private]),
    {ok, #{node => NodeTag, os_pid => os:getpid(), tab => Tab, seq => 0, fifo => true, seen_down => []}}.

handle_call(who, _From, S = #{node := N, os_pid := Os}) ->
    {reply, {N, self(), Os}, S};
handle_call({ping_peer, OtherNode}, _From, S) ->
    Res = net_adm:ping(OtherNode),
    {reply, Res, S};
handle_call({monitor_peer_node, OtherNode}, _From, S) ->
    ok = net_kernel:monitor_nodes(true),
    {reply, {monitoring, OtherNode}, S};
handle_call({rpc_other, OtherNode, Req}, _From, S) ->
    Res = gen_server:call({pz_srv, OtherNode}, Req, 5000),
    {reply, Res, S};
handle_call({put_ets, K, V}, _From, S = #{tab := Tab}) ->
    true = ets:insert(Tab, {K, V}),
    true = erlang:garbage_collect(),
    {reply, {ok, ets:info(Tab, size)}, S};
handle_call(get_state, _From, S = #{node := N, tab := Tab, seq := Seq, fifo := Fifo, seen_down := Down}) ->
    {reply, {N, Seq, Fifo, ets:info(Tab, size), lists:sort(Down)}, S};
handle_call(reset_seq, _From, S) ->
    {reply, ok, S#{seq => 0, fifo => true}};
handle_call(stop_srv, _From, S) ->
    {stop, normal, stopped, S}.

handle_cast({seq_msg, I, Check}, S = #{seq := L, fifo := F}) ->
    Ok1 = F andalso (I =:= L + 1) andalso (Check =:= I * 31 + 7),
    {noreply, S#{seq => I, fifo => Ok1}}.

handle_info({nodedown, Peer}, S = #{seen_down := Down}) ->
    {noreply, S#{seen_down => [Peer | Down]}};
handle_info(_Other, S) ->
    {noreply, S}.

terminate(_Reason, _S) ->
    ok.

peer_node() ->
    {ok, Pid} = gen_server:start({local, pz_srv}, ?MODULE, node(), []),
    MRef = monitor(process, Pid),
    receive
        {'DOWN', MRef, process, Pid, _} -> ok
    after 45000 ->
        ok
    end.

%% ── Coordinator on pz1@127.0.0.1 ────────────────────────────────────────────

wait_ping(_Node, 0) -> pang;
wait_ping(Node, N) ->
    case net_adm:ping(Node) of
        pong -> pong;
        pang ->
            timer:sleep(50),
            wait_ping(Node, N - 1)
    end.

call_retry(_Target, _Req, 0) -> error(retry_exhausted);
call_retry(Target, Req, N) ->
    try gen_server:call(Target, Req, 2000)
    catch _:_ ->
        timer:sleep(100),
        call_retry(Target, Req, N - 1)
    end.

wait_msg(Pat) ->
    receive
        Pat -> Pat
    after 10000 ->
        {timeout_waiting, Pat}
    end.

wait_peer_sees_down(_Node, _Target, 0) -> down_not_seen;
wait_peer_sees_down(Node, Target, N) ->
    {_, _, _, _, Downs} = gen_server:call({pz_srv, Node}, get_state, 5000),
    case lists:member(Target, Downs) of
        true -> seen_down_ok;
        false ->
            timer:sleep(100),
            wait_peer_sees_down(Node, Target, N - 1)
    end.

coordinator() ->
    N2 = 'pz2@127.0.0.1',
    N3 = 'pz3@127.0.0.1',
    ok = net_kernel:monitor_nodes(true),
    pong = wait_ping(N2, 200),
    pong = wait_ping(N3, 200),
    Up2 = wait_msg({nodeup, N2}),
    Up3 = wait_msg({nodeup, N3}),

    {N2, P2, Os2} = call_retry({pz_srv, N2}, who, 40),
    {N3, _P3, _Os3} = call_retry({pz_srv, N3}, who, 40),

    %% Establish full 3-node triangle mesh: pz3 connects directly to pz2 and monitors nodes!
    {monitoring, N2} = gen_server:call({pz_srv, N3}, {monitor_peer_node, N2}, 5000),
    pong = gen_server:call({pz_srv, N3}, {ping_peer, N2}, 5000),
    {ok, 1} = gen_server:call({pz_srv, N3}, {rpc_other, N2, {put_ets, mesh_init, 100}}, 5000),

    %% Monitor + remote link watcher on P2 from pz1
    MRef2 = monitor(process, P2),
    Parent = self(),
    _LW = spawn(fun() ->
        process_flag(trap_exit, true),
        link(P2),
        Parent ! lw_ready,
        Res = receive {'EXIT', P2, R} -> {link_exit, R} after 10000 -> lw_tmo end,
        Parent ! {lw_res, Res}
    end),
    receive lw_ready -> ok after 5000 -> error(lw_ready_tmo) end,

    %% Send 40 ordered casts to BOTH pz2 and pz3 + ETS writes
    lists:foreach(fun(I) ->
        gen_server:cast({pz_srv, N2}, {seq_msg, I, I * 31 + 7}),
        gen_server:cast({pz_srv, N3}, {seq_msg, I, I * 31 + 7})
    end, lists:seq(1, 40)),
    {ok, 2} = gen_server:call({pz_srv, N2}, {put_ets, pre_part, 200}, 5000),
    {ok, 1} = gen_server:call({pz_srv, N3}, {put_ets, pre_part, 300}, 5000),

    %% Asymmetric partition: pz1 disconnects pz2, while pz3 <-> pz2 REMAINS CONNECTED!
    true = erlang:disconnect_node(N2),
    Nd2 = wait_msg({nodedown, N2}),
    Mon2 = receive {'DOWN', MRef2, process, P2, R2} -> R2 after 10000 -> mon2_tmo end,
    LwRes = receive {lw_res, LR} -> LR after 10000 -> lw_res_tmo end,

    %% Verify pz3 can STILL talk directly to pz2 over the surviving triangle edge!
    {ok, 3} = gen_server:call({pz_srv, N3}, {rpc_other, N2, {put_ets, via_pz3_during_part, 400}}, 5000),

    %% Live reconnect pz1 <-> pz2 -> verify ETS state preserved (size = 3!) + 30 new casts
    pong = wait_ping(N2, 100),
    ReUp2 = wait_msg({nodeup, N2}),
    ok = call_retry({pz_srv, N2}, reset_seq, 20),
    lists:foreach(fun(I) ->
        gen_server:cast({pz_srv, N2}, {seq_msg, I, I * 31 + 7})
    end, lists:seq(1, 30)),
    St2AfterReconn = gen_server:call({pz_srv, N2}, get_state, 5000),

    %% Now real OS SIGKILL (kill -9) of pz2 -> BOTH pz1 AND pz3 must observe pz2 down!
    MRef2b = monitor(process, P2),
    KillFile = os:getenv("PHASE_Z_KILL_FILE"),
    ok = file:write_file(KillFile, Os2),
    Nd2Kill = wait_msg({nodedown, N2}),
    Mon2Kill = receive {'DOWN', MRef2b, process, P2, R2k} -> R2k after 15000 -> mon2k_tmo end,
    Pz3SawDown = wait_peer_sees_down(N3, N2, 80),

    %% Final surviving RPC to pz3 + clean stop
    {ok, 2} = gen_server:call({pz_srv, N3}, {put_ets, post_kill, 500}, 5000),
    St3Final = gen_server:call({pz_srv, N3}, get_state, 5000),
    stopped = gen_server:call({pz_srv, N3}, stop_srv, 5000),
    ok = net_kernel:monitor_nodes(false),

    {Up2, Up3, Nd2, Mon2, LwRes, ReUp2, St2AfterReconn, Nd2Kill, Mon2Kill, Pz3SawDown, St3Final}.
