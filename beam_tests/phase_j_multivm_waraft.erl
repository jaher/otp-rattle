-module(phase_j_multivm_waraft).

-include_lib("wa_raft/include/wa_raft.hrl").

-export([
    node_worker/0,
    node_rejoin/0,
    cluster_driver/0
]).

%% Unmodified WhatsApp/waraft running across 3 SEPARATE OS VM processes
%% (`n1@127.0.0.1`, `n2@127.0.0.1`, `n3@127.0.0.1`) using the DEFAULT
%% `wa_raft_distribution` (no custom distribution_module, zero patches to wa_raft).

cluster_nodes() ->
    ['n1@127.0.0.1', 'n2@127.0.0.1', 'n3@127.0.0.1'].

members() ->
    [#raft_identity{name = raft_server_kv_1, node = N} || N <- cluster_nodes()].

ensure_boot(DbBase) ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    case whereis(logger) of
        undefined -> {ok, _} = logger_server:start_link(), ok;
        _ -> ok
    end,
    case whereis(file_server_2) of
        undefined -> {ok, _} = file_server:start_link(), ok;
        _ -> ok
    end,
    case whereis(disk_log_sup) of
        undefined -> {ok, _} = disk_log_sup:start_link(), ok;
        _ -> ok
    end,
    case whereis(disk_log_server) of
        undefined -> {ok, _} = disk_log_server:start_link(), ok;
        _ -> ok
    end,
    case application:load(wa_raft) of
        ok -> ok;
        {error, {already_loaded, wa_raft}} -> ok;
        {error, _} ->
            AppSpec = {application, wa_raft, [
                {description, "Erlang implementation of RAFT Consensus Protocol"},
                {vsn, "1.0.0"},
                {modules, []},
                {applications, [kernel, stdlib]},
                {env, []},
                {mod, {wa_raft_app, []}}
            ]},
            case application:load(AppSpec) of
                ok -> ok;
                {error, {already_loaded, wa_raft}} -> ok
            end
    end,
    StdSpec = {application, stdlib,
               [{description, "ERTS CXC 138 10"}, {vsn, "8.1.3"}, {modules, []},
                {registered, []}, {applications, [kernel]}]},
    _ = application:load(StdSpec),
    {ok, _} = application:ensure_all_started(wa_raft),
    ok = application:set_env(kv_app, raft_database, DbBase),
    ok = application:set_env(kv_app, raft_heartbeat_interval_ms, 150),
    ok = application:set_env(kv_app, raft_election_timeout_ms, 1200),
    ok = application:set_env(kv_app, raft_election_timeout_ms_max, 2000),
    ok = application:set_env(kv_app, raft_election_weight, 5),
    ok = application:set_env(kv_app, raft_commit_batch_interval_ms, 0),
    {ok, RaftSup} = supervisor:start_child(wa_raft_app_sup, wa_raft_sup:child_spec(kv_app, [])),
    %% Uses DEFAULT unmodified wa_raft_distribution!
    {ok, _PartSup} = wa_raft_sup:start_partition(RaftSup, #{table => kv, partition => 1}),
    ok.

db_dir_for_self() ->
    Base = case os:getenv("WARAFT_CLUSTER_DIR") of
        false -> "/tmp/waraft_multivm";
        Dir -> Dir
    end,
    NodeStr = atom_to_list(node()),
    filename:join(Base, NodeStr).

start_and_bootstrap(DoBootstrap) ->
    DbDir = db_dir_for_self(),
    ok = ensure_boot(DbDir),
    case DoBootstrap of
        true ->
            Config = wa_raft_server:make_config(members()),
            ok = wa_raft_server:bootstrap(
                raft_server_kv_1,
                #raft_log_pos{index = 1, term = 1},
                Config,
                #{}
            );
        false ->
            ok
    end,
    register(raft_ctrl, self()),
    ok.

%% Worker node entry point (n2@127.0.0.1 and n3@127.0.0.1)
node_worker() ->
    ok = start_and_bootstrap(true),
    ctrl_loop().

%% Rejoining node entry point (after n3 is kill -9'd and restarted)
node_rejoin() ->
    ok = start_and_bootstrap(false),
    %% Ping surviving peers so they immediately discover n3 is back
    _ = [net_adm:ping(N) || N <- cluster_nodes(), N =/= node()],
    ctrl_loop().

ctrl_loop() ->
    receive
        {cmd, From, Ref, status} ->
            St = try
                {ok, wa_raft_server:status(raft_server_kv_1, state),
                     wa_raft_server:status(raft_server_kv_1, current_term),
                     wa_raft_server:status(raft_server_kv_1, last_applied)}
            catch C:R -> {err, C, R}
            end,
            From ! {resp, Ref, St},
            ctrl_loop();
        {cmd, From, Ref, {commit, Key, Val}} ->
            Res = try wa_raft_acceptor:commit(raft_acceptor_kv_1, {make_ref(), {write, kv, Key, Val}})
                  catch C:R -> {err, C, R} end,
            From ! {resp, Ref, Res},
            ctrl_loop();
        {cmd, From, Ref, {read, Key}} ->
            Res = try wa_raft_acceptor:read(raft_acceptor_kv_1, {read, kv, Key})
                  catch C:R -> {err, C, R} end,
            From ! {resp, Ref, Res},
            ctrl_loop();
        {cmd, From, Ref, {local_ets_read, Key}} ->
            Res = try wa_raft_storage:read(raft_storage_kv_1, {read, kv, Key})
                  catch C:R -> {err, C, R} end,
            From ! {resp, Ref, Res},
            ctrl_loop();
        {cmd, From, Ref, {handover, Target}} ->
            Res = try wa_raft_server:handover(raft_server_kv_1, Target)
                  catch C:R -> {err, C, R} end,
            From ! {resp, Ref, Res},
            ctrl_loop();
        {cmd, From, Ref, getpid} ->
            From ! {resp, Ref, os:getpid()},
            ctrl_loop();
        {cmd, From, Ref, stop} ->
            From ! {resp, Ref, ok},
            ok
    after 60000 ->
        timeout
    end.

remote_cmd(Node, Cmd) ->
    Ref = make_ref(),
    {raft_ctrl, Node} ! {cmd, self(), Ref, Cmd},
    receive
        {resp, Ref, Res} -> Res
    after 15000 ->
        {timeout, Node, Cmd}
    end.

wait_peers([], _Retries) -> ok;
wait_peers([N | Rest], Retries) when Retries > 0 ->
    case net_adm:ping(N) of
        pong ->
            case remote_cmd(N, status) of
                {ok, _, _, _} -> wait_peers(Rest, 200);
                _ ->
                    receive after 50 -> ok end,
                    wait_peers([N | Rest], Retries - 1)
            end;
        pang ->
            receive after 50 -> ok end,
            wait_peers([N | Rest], Retries - 1)
    end;
wait_peers([N | _], 0) ->
    error({peer_connect_timeout, N}).

wait_for_leader(Nodes, Retries) when Retries > 0 ->
    States = [{N, remote_cmd(N, status)} || N <- Nodes],
    Leaders = [N || {N, {ok, leader, _, _}} <- States],
    Followers = [N || {N, {ok, follower, _, _}} <- States],
    case {Leaders, length(Followers) >= length(Nodes) - 1} of
        {[L], true} -> {ok, L, States};
        _ ->
            receive after 80 -> ok end,
            wait_for_leader(Nodes, Retries - 1)
    end;
wait_for_leader(Nodes, 0) ->
    States = [{N, remote_cmd(N, status)} || N <- Nodes],
    error({no_leader_elected, States}).

wait_for_replicated(Node, Key, Expected, Retries) when Retries > 0 ->
    case remote_cmd(Node, {local_ets_read, Key}) of
        {ok, Expected} -> ok;
        _ ->
            receive after 60 -> ok end,
            wait_for_replicated(Node, Key, Expected, Retries - 1)
    end;
wait_for_replicated(Node, Key, Expected, 0) ->
    Got = remote_cmd(Node, {local_ets_read, Key}),
    error({replication_timeout, Node, Key, Expected, Got}).

wait_for_new_leader(Nodes, OldLeader, Retries) when Retries > 0 ->
    States = [{N, remote_cmd(N, status)} || N <- Nodes],
    case [N || {N, {ok, leader, _, _}} <- States, N =/= OldLeader] of
        [NewL] -> {ok, NewL, States};
        _ ->
            receive after 80 -> ok end,
            wait_for_new_leader(Nodes, OldLeader, Retries - 1)
    end;
wait_for_new_leader(Nodes, OldLeader, 0) ->
    States = [{N, remote_cmd(N, status)} || N <- Nodes],
    error({handover_timeout, OldLeader, States}).

%% Driver runs on n1@127.0.0.1 and orchestrates the full 3-VM Raft lifecycle
cluster_driver() ->
    ok = start_and_bootstrap(true),
    Peers = [N || N <- cluster_nodes(), N =/= node()],
    ok = wait_peers(Peers, 200),
    %% Spawn local ctrl handler in background so remote_cmd(node(), ...) works uniformly
    Self = self(),
    _ = spawn_link(fun() ->
        unregister(raft_ctrl),
        register(raft_ctrl, self()),
        Self ! ctrl_ready,
        ctrl_loop()
    end),
    receive ctrl_ready -> ok end,

    %% Step 1: Real 3-VM Raft leader election over TCP
    {ok, Leader1, _States1} = wait_for_leader(cluster_nodes(), 150),
    Followers1 = [N || N <- cluster_nodes(), N =/= Leader1],

    %% Step 2: Replicated writes via wa_raft_acceptor:commit on the elected leader
    ok = remote_cmd(Leader1, {commit, alpha, 1000}),
    ok = remote_cmd(Leader1, {commit, beta, <<"replicated_across_3_vms">>}),
    {ok, 1000} = remote_cmd(Leader1, {read, alpha}),
    {ok, <<"replicated_across_3_vms">>} = remote_cmd(Leader1, {read, beta}),

    %% Step 3: Verify BOTH follower OS processes replicated the committed entries to their local storage!
    [ok = wait_for_replicated(F, beta, <<"replicated_across_3_vms">>, 100) || F <- Followers1],

    %% Step 4: Verify leadership handover across OS processes!
    [TargetFollower | _] = Followers1,
    {ok, TargetFollower} = remote_cmd(Leader1, {handover, TargetFollower}),
    {ok, Leader2, _States2} = wait_for_new_leader(cluster_nodes(), Leader1, 150),
    HandoverOk = (Leader2 =:= TargetFollower),

    %% Step 5: Commit & read on the NEW leader after handover, replicated to all 3 VMs!
    ok = remote_cmd(Leader2, {commit, gamma, 4242}),
    {ok, 4242} = remote_cmd(Leader2, {read, gamma}),
    [ok = wait_for_replicated(N, gamma, 4242, 100) || N <- cluster_nodes()],

    %% Step 6: Record a follower's OS PID to a trigger file if WARAFT_KILL_TEST=1 so shell harness can `kill -9` it!
    SurvivorResult = case os:getenv("WARAFT_KILL_FILE") of
        false ->
            skipped;
        KillFile ->
            %% Pick a follower that is NOT n1 (our driver node)
            KillCand = hd([N || N <- cluster_nodes(), N =/= Leader2, N =/= node()]),
            KillPid = remote_cmd(KillCand, getpid),
            MRef = erlang:monitor(process, {raft_ctrl, KillCand}),
            ok = file:write_file(KillFile, list_to_binary(KillPid)),
            %% Wait for real OS `kill -9` TCP EOF -> `{'DOWN', MRef, process, _, noconnection}`
            DownReason = receive
                {'DOWN', MRef, process, _, R} -> R
            after 15000 ->
                error(kill_down_timeout)
            end,
            %% With 1 of 3 OS processes dead (`kill -9`), 2/3 quorum MUST still commit & read!
            ok = remote_cmd(Leader2, {commit, after_kill, 9999}),
            {ok, 9999} = remote_cmd(Leader2, {read, after_kill}),
            {killed_detected, DownReason =:= noconnection, quorum_commit_ok}
    end,

    %% Clean stop remaining worker nodes
    [_ = remote_cmd(N, stop) || N <- Peers],
    {
        elected_ok,
        length(Followers1) =:= 2,
        replicated_all_3_vms,
        HandoverOk,
        post_handover_commit_ok,
        SurvivorResult
    }.
