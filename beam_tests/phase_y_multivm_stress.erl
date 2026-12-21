-module(phase_y_multivm_stress).
%% Phase Y: Live 3-VM Distributed gen_server + Concurrent Bidirectional Storm +
%% Remote link/trap_exit + Partition / Live Reconnect / SIGKILL Failover Stress.
%% Compiles purely in Rattle (ZERO erlc, ZERO OTP .beam) and diffs =:= 3-VM OTP 29.2!
-behaviour(gen_server).
-export([coordinator/0, server_node/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

%% ── Distributed gen_server running on py2@127.0.0.1 and py3@127.0.0.1 ───────

init(Args) ->
    process_flag(trap_exit, true),
    {ok, #{os_pid => os:getpid(), count => 0, sum => 0, last_seq => 0, fifo_ok => true, tag => Args}}.

handle_call(who, _From, State = #{os_pid := OsPid}) ->
    {reply, {node(), self(), OsPid}, State};
handle_call({add, N}, _From, State = #{count := C, sum := S}) ->
    NewS = S + N,
    {reply, {ok, node(), C + 1, NewS}, State#{count => C + 1, sum => NewS}};
handle_call(stats, _From, State = #{count := C, sum := S, last_seq := L, fifo_ok := F}) ->
    {reply, {node(), C, S, L, F}, State};
handle_call(reset_stream, _From, State) ->
    {reply, ok, State#{last_seq => 0, fifo_ok => true}};
handle_call(stop_srv, _From, State) ->
    {stop, normal, stopped, State}.

handle_cast({cast_seq, Seq, Val}, State = #{last_seq := L, fifo_ok := F, sum := S}) ->
    Ok1 = F andalso (Seq =:= L + 1) andalso (Val =:= (Seq * 17 + 3)),
    {noreply, State#{last_seq => Seq, fifo_ok => Ok1, sum => S + Seq}}.

handle_info(_Info, State) ->
    {noreply, State}.

terminate(_Reason, _State) ->
    ok.

server_node() ->
    {ok, Pid} = gen_server:start({local, py_srv}, ?MODULE, node(), []),
    MRef = monitor(process, Pid),
    receive
        {'DOWN', MRef, process, Pid, _Reason} -> ok
    after 45000 ->
        ok
    end.

%% ── Coordinator on py1@127.0.0.1 ────────────────────────────────────────────

wait_ping(_Node, 0) -> pang;
wait_ping(Node, N) ->
    case net_adm:ping(Node) of
        pong -> pong;
        pang ->
            timer:sleep(50),
            wait_ping(Node, N - 1)
    end.

call_with_retry(_Target, _Req, 0) ->
    error(call_retry_exhausted);
call_with_retry(Target, Req, N) ->
    try
        gen_server:call(Target, Req, 1500)
    catch _:_ ->
        timer:sleep(100),
        call_with_retry(Target, Req, N - 1)
    end.

wait_msg(Expected) ->
    receive
        Expected -> Expected
    after 10000 ->
        {timeout_waiting, Expected}
    end.

coordinator() ->
    N2 = 'py2@127.0.0.1',
    N3 = 'py3@127.0.0.1',
    ok = net_kernel:monitor_nodes(true),
    pong = wait_ping(N2, 200),
    pong = wait_ping(N3, 200),
    Up2 = wait_msg({nodeup, N2}),
    Up3 = wait_msg({nodeup, N3}),

    %% Discover remote gen_server PIDs + OS PIDs
    {N2, P2, _Os2} = call_with_retry({py_srv, N2}, who, 40),
    {N3, P3, Os3} = call_with_retry({py_srv, N3}, who, 40),

    %% Monitor BOTH remote gen_servers + link a dedicated trap_exit watcher to P2!
    MRef2 = monitor(process, P2),
    MRef3 = monitor(process, P3),
    Parent = self(),
    LinkWatcher = spawn(fun() ->
        process_flag(trap_exit, true),
        link(P2),
        Parent ! link_ready,
        Res = receive
            {'EXIT', P2, R} -> {exit_seen, R}
        after 10000 ->
            link_exit_timeout
        end,
        Parent ! {link_watcher_res, Res}
    end),
    receive link_ready -> ok after 5000 -> error(link_ready_timeout) end,

    %% 1. Concurrent bidirectional storm: 60 ordered gen_server:casts + 10 synchronous gen_server:calls to BOTH N2 & N3!
    lists:foreach(fun(I) ->
        gen_server:cast({py_srv, N2}, {cast_seq, I, I * 17 + 3}),
        gen_server:cast({py_srv, N3}, {cast_seq, I, I * 17 + 3}),
        case I rem 10 of
            0 ->
                {ok, N2, _, _} = gen_server:call({py_srv, N2}, {add, I}, 5000),
                {ok, N3, _, _} = gen_server:call({py_srv, N3}, {add, I}, 5000);
            _ -> ok
        end
    end, lists:seq(1, 60)),
    St2Before = gen_server:call({py_srv, N2}, stats, 5000),
    St3Before = gen_server:call({py_srv, N3}, stats, 5000),

    %% 2. Partition N2 via erlang:disconnect_node -> nodedown + monitor DOWN + link EXIT noconnection!
    true = erlang:disconnect_node(N2),
    Nd2 = wait_msg({nodedown, N2}),
    MonDown2 = receive {'DOWN', MRef2, process, P2, R2} -> R2 after 10000 -> mon2_tmo end,
    LinkRes = receive {link_watcher_res, LR} -> LR after 10000 -> lw_tmo end,
    _ = LinkWatcher,
    %% Verify N3 gen_server still responds while N2 is partitioned
    {ok, N3, 7, _} = gen_server:call({py_srv, N3}, {add, 100}, 5000),

    %% 3. Live Reconnect N2 -> nodeup + fresh gen_server:call + 40 post-reconnect casts!
    pong = wait_ping(N2, 100),
    ReUp2 = wait_msg({nodeup, N2}),
    ok = call_with_retry({py_srv, N2}, reset_stream, 20),
    lists:foreach(fun(I) ->
        gen_server:cast({py_srv, N2}, {cast_seq, I, I * 17 + 3})
    end, lists:seq(1, 40)),
    St2AfterReconn = gen_server:call({py_srv, N2}, stats, 5000),

    %% 4. Real OS SIGKILL (kill -9) of N3 -> nodedown + remote monitor DOWN noconnection!
    KillFile = os:getenv("PHASE_Y_KILL_FILE"),
    ok = file:write_file(KillFile, Os3),
    Nd3 = wait_msg({nodedown, N3}),
    MonDown3 = receive {'DOWN', MRef3, process, P3, R3} -> R3 after 15000 -> mon3_tmo end,
    NodesFinal = lists:sort(nodes()),

    %% Final post-kill gen_server:call + clean stop on surviving N2
    FinalAdd2 = gen_server:call({py_srv, N2}, {add, 500}, 5000),
    stopped = gen_server:call({py_srv, N2}, stop_srv, 5000),
    ok = net_kernel:monitor_nodes(false),

    {Up2, Up3, St2Before, St3Before,
     Nd2, MonDown2, LinkRes,
     ReUp2, St2AfterReconn,
     Nd3, MonDown3, NodesFinal, FinalAdd2}.
