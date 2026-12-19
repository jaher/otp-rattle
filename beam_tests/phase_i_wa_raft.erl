-module(phase_i_wa_raft).

-include_lib("wa_raft/include/wa_raft.hrl").

-export([
    i_ets_wa_raft_bifs/0,
    i_single_node_readme/0,
    i_single_node_crash_recovery/0,
    i_three_member_quorum_and_handover/0
]).

ensure_otp_boot() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    case whereis(logger) of
        undefined ->
            {ok, _} = logger_server:start_link(),
            ok;
        _ -> ok
    end,
    case whereis(file_server_2) of
        undefined ->
            {ok, _} = file_server:start_link(),
            ok;
        _ -> ok
    end,
    case whereis(disk_log_sup) of
        undefined ->
            {ok, _} = disk_log_sup:start_link(),
            ok;
        _ -> ok
    end,
    case whereis(disk_log_server) of
        undefined ->
            {ok, _} = disk_log_server:start_link(),
            ok;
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
    ok.

wait_for_state(Server, WantState, Retries) when Retries > 0 ->
    Res = try wa_raft_server:status(Server, state) catch _:_ -> err end,
    case Res of
        WantState -> ok;
        _ ->
            receive after 15 -> ok end,
            wait_for_state(Server, WantState, Retries - 1)
    end;
wait_for_state(Server, WantState, 0) ->
    Last = try wa_raft_server:status(Server, state) catch C:R -> {C, R} end,
    {timeout, Server, WantState, Last}.

wait_for_new_pid(Name, OldPid, Retries) when Retries > 0 ->
    case whereis(Name) of
        P when is_pid(P), P =/= OldPid -> {ok, P};
        _ ->
            receive after 15 -> ok end,
            wait_for_new_pid(Name, OldPid, Retries - 1)
    end;
wait_for_new_pid(Name, OldPid, 0) ->
    {timeout_restart, Name, OldPid}.

wait_for_handover(Router, Retries) when Retries > 0 ->
    Stats = phase_i_dist_harness:get_stats(Router),
    case maps:get(handover_to, Stats) of
        undefined ->
            receive after 15 -> ok end,
            wait_for_handover(Router, Retries - 1);
        Peer ->
            {ok, Peer, Stats}
    end;
wait_for_handover(Router, 0) ->
    {timeout, phase_i_dist_harness:get_stats(Router)}.

%% ── Regression probe for Phase I ETS + MD5 BIFs exposed by wa_raft ──────────
i_ets_wa_raft_bifs() ->
    ok = ensure_otp_boot(),
    T = ets:new(wa_raft_ets_reg, [ordered_set]),
    true = ets:update_element(T, k1, {2, new_v}, {k1, def_v}),
    L1 = ets:lookup(T, k1),
    true = ets:update_element(T, k2, [{2, v2}, {3, extra}], {k2, x, y}),
    L2 = ets:lookup(T, k2),
    false = ets:update_element(T, missing, {2, nope}),
    true = ets:insert(T, {k3, 30}),
    FL = ets:first_lookup(T),
    LL = ets:last_lookup(T),
    NL = ets:next_lookup(T, k1),
    PL = ets:prev_lookup(T, k3),
    PR = ets:prev(T, k3),
    PR0 = ets:prev(T, k1),
    Info = ets:info(T),
    InfoSize = proplists:get_value(size, Info),
    InfoType = proplists:get_value(type, Info),
    SR_all = ets:select_reverse(T, [{{'$1', '$2'}, [], ['$1']}]),
    {Chunk1, Cont1} = ets:select_reverse(T, [{{'$1', '$2'}, [], ['$1']}], 1),
    {Chunk2, _Cont2} = ets:select_reverse(Cont1),
    %% ets:tab2file/2 + ets:file2tab/1 roundtrip + incremental md5_init/update/final
    T2FPath = "/tmp/wa_raft_phase_i/t2f_reg.ets",
    ok = ets:tab2file(T, T2FPath),
    {ok, T2} = ets:file2tab(T2FPath),
    T2List = ets:tab2list(T2),
    true = ets:delete(T2),
    ok = file:delete(T2FPath),
    true = ets:delete(T),
    Md5Inc = erlang:md5_final(erlang:md5_update(erlang:md5_update(erlang:md5_init(), <<"wa_">>), <<"raft">>)),
    Md5Ok = (Md5Inc =:= erlang:md5(<<"wa_raft">>)),
    %% OTP 28+ map comprehensions over ordered/reversed/empty maps:iterator/2
    McEmpty = [K || K := _V <- maps:iterator(#{}, ordered)],
    McOrd = [{K, V} || K := V <- maps:iterator(#{b => 2, a => 1, c => 3}, ordered)],
    McRev = [{K, V} || K := V <- maps:iterator(#{b => 2, a => 1, c => 3}, reversed)],
    %% file:consult/1 via file_server_2 -> file_io_server -> io:read
    CPath = "/tmp/wa_raft_phase_i/consult_reg.terms",
    ok = file:write_file(CPath, <<"{alpha, 1}.\n{beta, [2, 3]}.\n">>),
    {ok, Consulted} = file:consult(CPath),
    ok = file:delete(CPath),
    {L1, L2, FL, LL, NL, PL, PR, PR0, InfoSize, InfoType, SR_all, Chunk1, Chunk2, T2List, Md5Ok, McEmpty, McOrd, McRev, Consulted}.

%% ── Scenario 1: Exact WhatsApp/waraft README single-node flow end-to-end ────
i_single_node_readme() ->
    ok = ensure_otp_boot(),
    DbBase = "/tmp/wa_raft_phase_i/single",
    _ = file:delete(filename:join([DbBase, "test.1", "state"])),
    ok = application:set_env(test_app, raft_database, DbBase),
    ok = application:set_env(test_app, raft_commit_batch_interval_ms, 0),
    {ok, RaftSup} = supervisor:start_child(wa_raft_app_sup, wa_raft_sup:child_spec(test_app, [])),
    {ok, _PartSup} = wa_raft_sup:start_partition(RaftSup, #{table => test, partition => 1}),
    %% Step 1: Newly started partition starts in `stalled` state
    S0 = wa_raft_server:status(raft_server_test_1, state),
    %% Step 2: Build single-member configuration and bootstrap
    Config = wa_raft_server:make_config([
        #raft_identity{name = raft_server_test_1, node = node()}
    ]),
    ok = wa_raft_server:bootstrap(
        raft_server_test_1,
        #raft_log_pos{index = 1, term = 1},
        Config,
        #{}
    ),
    %% Step 3: Single-member bootstrap promotes server immediately to `leader`
    S1 = wa_raft_server:status(raft_server_test_1, state),
    %% Step 4: Commit write and perform strongly consistent read (exact README ops)
    ok = wa_raft_acceptor:commit(raft_acceptor_test_1, {make_ref(), {write, test, key, 1000}}),
    R1 = wa_raft_acceptor:read(raft_acceptor_test_1, {read, test, key}),
    %% Step 5: Additional write + overwrite + strongly consistent reads
    ok = wa_raft_acceptor:commit(raft_acceptor_test_1, {make_ref(), {write, test, key2, <<"raft_in_rattle">>}}),
    ok = wa_raft_acceptor:commit(raft_acceptor_test_1, {make_ref(), {write, test, key, 2000}}),
    R2 = wa_raft_acceptor:read(raft_acceptor_test_1, {read, test, key2}),
    R3 = wa_raft_acceptor:read(raft_acceptor_test_1, {read, test, key}),
    LeaderOk = (wa_raft_info:get_leader(test, 1) =:= node()),
    %% Clean teardown
    ok = wa_raft_sup:stop_partition(RaftSup, test, 1),
    _ = supervisor:terminate_child(wa_raft_app_sup, maps:get(id, wa_raft_sup:child_spec(test_app, []))),
    _ = supervisor:delete_child(wa_raft_app_sup, maps:get(id, wa_raft_sup:child_spec(test_app, []))),
    {S0, S1, R1, R2, R3, LeaderOk}.

%% ── Scenario 2: Partition crash (`kill`) + `wa_raft_part_sup` one_for_all restart + durable state reload
i_single_node_crash_recovery() ->
    ok = ensure_otp_boot(),
    DbBase = "/tmp/wa_raft_phase_i/recov",
    _ = file:delete(filename:join([DbBase, "recov.1", "state"])),
    ok = application:set_env(recov_app, raft_database, DbBase),
    ok = application:set_env(recov_app, raft_commit_batch_interval_ms, 0),
    {ok, RaftSup} = supervisor:start_child(wa_raft_app_sup, wa_raft_sup:child_spec(recov_app, [])),
    {ok, _PartSup} = wa_raft_sup:start_partition(RaftSup, #{table => recov, partition => 1}),
    Config = wa_raft_server:make_config([
        #raft_identity{name = raft_server_recov_1, node = node()}
    ]),
    ok = wa_raft_server:bootstrap(raft_server_recov_1, #raft_log_pos{index = 1, term = 1}, Config, #{}),
    leader = wa_raft_server:status(raft_server_recov_1, state),
    ok = wa_raft_acceptor:commit(raft_acceptor_recov_1, {make_ref(), {write, recov, pre, 111}}),
    {ok, 111} = wa_raft_acceptor:read(raft_acceptor_recov_1, {read, recov, pre}),
    %% Verify durable state file was written with CRC-32 to host disk
    {ok, StateTerms} = file:consult(filename:join([DbBase, "recov.1", "state"])),
    HasCrc = lists:keymember(crc, 1, StateTerms),
    %% Kill wa_raft_server violently -> wa_raft_part_sup (one_for_all) restarts all 6 children
    OldPid = whereis(raft_server_recov_1),
    true = is_pid(OldPid),
    exit(OldPid, kill),
    {ok, _NewPid} = wait_for_new_pid(raft_server_recov_1, OldPid, 100),
    ok = wait_for_state(raft_server_recov_1, stalled, 100),
    %% Reloaded durable state file preserved term >= 1 from host disk!
    TermAfterRestart = wa_raft_server:status(raft_server_recov_1, current_term),
    %% Re-bootstrap (default ETS storage is in-memory per README) and resume commits/reads
    ok = wa_raft_server:bootstrap(raft_server_recov_1, #raft_log_pos{index = 1, term = TermAfterRestart + 1}, Config, #{}),
    leader = wa_raft_server:status(raft_server_recov_1, state),
    ok = wa_raft_acceptor:commit(raft_acceptor_recov_1, {make_ref(), {write, recov, post, 222}}),
    RPost = wa_raft_acceptor:read(raft_acceptor_recov_1, {read, recov, post}),
    ok = wa_raft_sup:stop_partition(RaftSup, recov, 1),
    _ = supervisor:terminate_child(wa_raft_app_sup, maps:get(id, wa_raft_sup:child_spec(recov_app, []))),
    _ = supervisor:delete_child(wa_raft_app_sup, maps:get(id, wa_raft_sup:child_spec(recov_app, []))),
    {HasCrc, TermAfterRestart >= 1, RPost}.

%% ── Scenario 3: 3-member Raft consensus (election quorum, replicated commit/read, handover)
%% Runs unmodified wa_raft_server in a 3-member config [node(), peer2@local, peer3@local]
%% using wa_raft's pluggable raft_distribution_module (phase_i_dist_harness) in one VM.
i_three_member_quorum_and_handover() ->
    ok = ensure_otp_boot(),
    Router = phase_i_dist_harness:start_router(),
    DbBase = "/tmp/wa_raft_phase_i/quorum",
    _ = file:delete(filename:join([DbBase, "qtest.1", "state"])),
    ok = application:set_env(quorum_app, raft_database, DbBase),
    ok = application:set_env(quorum_app, raft_heartbeat_interval_ms, 200),
    ok = application:set_env(quorum_app, raft_election_timeout_ms, 5000),
    ok = application:set_env(quorum_app, raft_election_timeout_ms_max, 6000),
    ok = application:set_env(quorum_app, raft_election_weight, 5),
    ok = application:set_env(quorum_app, raft_commit_batch_interval_ms, 0),
    {ok, RaftSup} = supervisor:start_child(wa_raft_app_sup, wa_raft_sup:child_spec(quorum_app, [])),
    {ok, _} = wa_raft_sup:start_partition(RaftSup, #{
        table => qtest,
        partition => 1,
        distribution_module => phase_i_dist_harness
    }),
    Members = [
        #raft_identity{name = raft_server_qtest_1, node = node()},
        #raft_identity{name = raft_server_qtest_1, node = 'peer2@local'},
        #raft_identity{name = raft_server_qtest_1, node = 'peer3@local'}
    ],
    Config = wa_raft_server:make_config(Members),
    ok = wa_raft_server:bootstrap(raft_server_qtest_1, #raft_log_pos{index = 1, term = 1}, Config, #{}),
    %% 3-member bootstrap stays follower (cannot lead without quorum!)
    SBoot = wa_raft_server:status(raft_server_qtest_1, state),
    %% Trigger election -> sends RequestVote to peer2@local & peer3@local -> peer2@local grants vote -> 2/3 quorum -> leader!
    ok = wa_raft_server:trigger_election(raft_server_qtest_1),
    ok = wait_for_state(raft_server_qtest_1, leader, 100),
    SElected = wa_raft_server:status(raft_server_qtest_1, state),
    %% Replicated commit + strongly consistent quorum read
    ok = wa_raft_acceptor:commit(raft_acceptor_qtest_1, {make_ref(), {write, qtest, k1, 42}}),
    ok = wa_raft_acceptor:commit(raft_acceptor_qtest_1, {make_ref(), {write, qtest, k2, <<"quorum_ok">>}}),
    R1 = wa_raft_acceptor:read(raft_acceptor_qtest_1, {read, qtest, k1}),
    R2 = wa_raft_acceptor:read(raft_acceptor_qtest_1, {read, qtest, k2}),
    %% Deliberate leader handover request -> emits real Handover RPC to peer2@local
    {ok, 'peer2@local'} = wa_raft_server:handover(raft_server_qtest_1, 'peer2@local'),
    {ok, HandoverTarget, Stats} = wait_for_handover(Router, 100),
    RvPeers = maps:get(rv_peers, Stats),
    AeSent = maps:get(ae_count, Stats) > 0,
    %% Teardown
    ok = wa_raft_sup:stop_partition(RaftSup, qtest, 1),
    _ = supervisor:terminate_child(wa_raft_app_sup, maps:get(id, wa_raft_sup:child_spec(quorum_app, []))),
    _ = supervisor:delete_child(wa_raft_app_sup, maps:get(id, wa_raft_sup:child_spec(quorum_app, []))),
    ok = phase_i_dist_harness:stop_router(Router),
    {SBoot, SElected, RvPeers, AeSent, R1, R2, HandoverTarget}.
