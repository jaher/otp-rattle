-module(phase_x_dist_partition).
%% Phase X: Live 3-VM TCP Distribution Partition, Node-Down, Reconnect & SIGKILL Stress.
%% Compiles purely in Rattle (ZERO erlc) and diffs identically 3 Rattle VMs =:= 3 OTP 29.2 VMs!
-export([coordinator/0, peer_worker/0]).

wait_ping(_Node, 0) -> pang;
wait_ping(Node, N) ->
    case net_adm:ping(Node) of
        pong -> pong;
        pang ->
            timer:sleep(50),
            wait_ping(Node, N - 1)
    end.

handshake_worker(_Node, 0) ->
    error(worker_handshake_timeout);
handshake_worker(Node, N) ->
    {px_worker, Node} ! {hello, self()},
    receive
        {worker_info, Pid, OsPid} -> {Pid, OsPid}
    after 150 ->
        handshake_worker(Node, N - 1)
    end.

payload(I) ->
    case I rem 4 of
        0 -> (1 bsl 75) + I;
        1 -> #{seq => I, neg_z => -0.0, bits => <<I:11>>};
        2 -> [I | tail_x];
        3 -> <<"px_msg_", (integer_to_binary(I))/binary>>
    end.

peer_worker() ->
    register(px_worker, self()),
    OsPid = os:getpid(),
    worker_loop(OsPid, 0, true).

worker_loop(OsPid, LastSeq, FifoOk) ->
    receive
        {hello, From} ->
            From ! {worker_info, self(), OsPid},
            worker_loop(OsPid, LastSeq, FifoOk);
        {reset_seq, From} ->
            From ! reset_ok,
            worker_loop(OsPid, 0, true);
        {stream, Seq, Pay} ->
            Ok1 = FifoOk andalso (Seq =:= LastSeq + 1) andalso (Pay =:= payload(Seq)),
            worker_loop(OsPid, Seq, Ok1);
        {rpc, Ref, From, Tag} ->
            From ! {rpc_ack, Ref, {node(), Tag, LastSeq, FifoOk}},
            worker_loop(OsPid, LastSeq, FifoOk);
        {shutdown, From} ->
            From ! shutdown_ack,
            ok
    after 30000 ->
        ok
    end.

wait_nodedown(Target) ->
    receive
        {nodedown, Target} -> {nodedown, Target}
    after 10000 ->
        {nodedown_timeout, Target}
    end.

wait_nodeup(Target) ->
    receive
        {nodeup, Target} -> {nodeup, Target}
    after 10000 ->
        {nodeup_timeout, Target}
    end.

do_rpc(Pid, Tag) ->
    Ref = make_ref(),
    Pid ! {rpc, Ref, self(), Tag},
    receive
        {rpc_ack, Ref, Res} -> Res
    after 10000 ->
        error({rpc_timeout, Tag})
    end.

coordinator() ->
    N2 = 'px2@127.0.0.1',
    N3 = 'px3@127.0.0.1',
    %% Phase 1: Full 3-node mesh connect + node monitoring + remote process monitors
    ok = net_kernel:monitor_nodes(true),
    pong = wait_ping(N2, 200),
    pong = wait_ping(N3, 200),
    Up2 = wait_nodeup(N2),
    Up3 = wait_nodeup(N3),
    {P2, _Os2} = handshake_worker(N2, 80),
    {P3, Os3} = handshake_worker(N3, 80),
    MRef2 = monitor(process, P2),
    MRef3 = monitor(process, P3),

    %% Baseline 50 ordered ETF messages to BOTH peers
    lists:foreach(fun(I) ->
        P2 ! {stream, I, payload(I)},
        P3 ! {stream, I, payload(I)}
    end, lists:seq(1, 50)),
    Base2 = do_rpc(P2, base2),
    Base3 = do_rpc(P3, base3),

    %% Phase 2: Logical partition via erlang:disconnect_node(N2)
    DiscOk = erlang:disconnect_node(N2),
    Nd2 = wait_nodedown(N2),
    Down2 = receive
        {'DOWN', MRef2, process, P2, R2} -> R2
    after 10000 ->
        down2_timeout
    end,
    NodesDuringPart = lists:sort(nodes()),
    %% Confirm N3 is completely unaffected during N2 partition
    P3 ! {stream, 51, payload(51)},
    DuringPart3 = do_rpc(P3, during_part),

    %% Phase 3: Live Reconnect to N2 -> nodeup + fresh monitor + 100 ordered ETF msgs + RPC
    pong = wait_ping(N2, 100),
    ReUp2 = wait_nodeup(N2),
    {P2b, _} = handshake_worker(N2, 80),
    MRef2b = monitor(process, P2b),
    P2b ! {reset_seq, self()},
    receive reset_ok -> ok after 5000 -> error(reset_timeout) end,
    lists:foreach(fun(I) ->
        P2b ! {stream, I, payload(I)}
    end, lists:seq(1, 100)),
    PostReconn2 = do_rpc(P2b, post_reconnect),

    %% Phase 4: Abrupt OS SIGKILL (kill -9) of N3 -> nodedown + remote monitor DOWN noconnection
    KillFile = os:getenv("PHASE_X_KILL_FILE"),
    ok = file:write_file(KillFile, Os3),
    Nd3 = wait_nodedown(N3),
    Down3 = receive
        {'DOWN', MRef3, process, P3, R3} -> R3
    after 15000 ->
        down3_timeout
    end,
    NodesAfterKill = lists:sort(nodes()),

    %% Final post-kill RPC to surviving N2 + clean shutdown
    P2b ! {stream, 101, payload(101)},
    Final2 = do_rpc(P2b, post_kill),
    true = demonitor(MRef2b, [flush]),
    P2b ! {shutdown, self()},
    receive shutdown_ack -> ok after 5000 -> ok end,
    ok = net_kernel:monitor_nodes(false),

    {Up2, Up3, Base2, Base3,
     DiscOk, Nd2, Down2, NodesDuringPart, DuringPart3,
     ReUp2, PostReconn2,
     Nd3, Down3, NodesAfterKill, Final2}.
