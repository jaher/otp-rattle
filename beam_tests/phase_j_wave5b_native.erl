-module(phase_j_wave5b_native).
-export([
    test_dets_full_lifecycle/0,
    test_dets_utils_and_v9/0,
    test_pg_full_lifecycle/0,
    test_erpc_and_rpc/0,
    test_global_group_and_peer/0
]).

%% 1. `dets` (64/64) + `dets_server` (17/17) full persistent lifecycle
test_dets_full_lifecycle() ->
    Path = "/tmp/w5b_dets_native.dets",
    _ = file:delete(Path),
    {ok, T1} = dets:open_file(w5b_tab, [{file, Path}, {type, set}]),
    ok = dets:insert(T1, [{a, 10}, {b, 20}, {c, 30}]),
    IN1 = dets:insert_new(T1, {d, 40}),
    IN2 = dets:insert_new(T1, {a, 999}),
    UC = dets:update_counter(T1, c, 5),
    InfoType = dets:info(T1, type),
    InfoKp = dets:info(T1, keypos),
    InfoSz = dets:info(T1, size),
    InfoMissing = dets:info(no_such_w5b_tab),
    MemA = dets:member(T1, a),
    MemZ = dets:member(T1, z),
    LK = lists:sort(dets:lookup_keys(T1, [a, c, z])),
    ok = dets:sync(T1),
    IsDets = dets:is_dets_file(Path),
    ok = dets:close(T1),
    %% Reopen from host disk and verify persistence!
    {ok, T2} = dets:open_file(w5b_tab, [{file, Path}]),
    L1 = dets:lookup(T2, c),
    ok = dets:delete(T2, b),
    L2 = dets:lookup(T2, b),
    Folded = lists:sort(dets:foldl(fun(X, Acc) -> [X | Acc] end, [], T2)),
    Matched = lists:sort(dets:match(T2, {'$1', '$2'})),
    Selected = lists:sort(dets:select(T2, [{{'$1', '$2'}, [{'>', '$2', 15}], ['$1']}])),
    Trav = lists:sort(dets:traverse(T2, fun({K, V}) when V >= 35 -> {continue, K}; (_) -> continue end)),
    %% to_ets / from_ets round-trip
    EtsT = ets:new(w5b_ets_tmp, [set]),
    EtsT = dets:to_ets(T2, EtsT),
    EtsSz = ets:info(EtsT, size),
    ok = dets:delete_all_objects(T2),
    SzAfterClear = dets:info(T2, size),
    ok = dets:from_ets(T2, EtsT),
    SzAfterFrom = dets:info(T2, size),
    ets:delete(EtsT),
    DelCnt = dets:select_delete(T2, [{{'$1', '$2'}, [{'>', '$2', 35}], [true]}]),
    ok = dets:close(T2),
    _ = file:delete(Path),
    {
        IN1, IN2, UC, InfoType, InfoKp, InfoSz, InfoMissing, MemA, MemZ, LK,
        IsDets, L1, L2, Folded, Matched, Selected, Trav,
        EtsSz, SzAfterClear, SzAfterFrom, DelCnt,
        length(dets:module_info(exports)),
        length(dets_server:module_info(exports)),
        length(dets_utils:module_info(exports)),
        length(dets_v9:module_info(exports))
    }.

%% 2. `dets_utils` (58/58) + `dets_v9` (25/25)
test_dets_utils_and_v9() ->
    CT = [dets_utils:code_to_type(I) || I <- [1, 2, 3]],
    TC = [dets_utils:type_to_code(T) || T <- [set, bag, duplicate_bag]],
    Cmps = {
        dets_utils:cmp(1, 2),
        dets_utils:cmp(2, 2),
        dets_utils:cmp(3, 2),
        dets_utils:cmp(1, 1.0)
    },
    Logs = [dets_utils:log2(N) || N <- [1, 2, 3, 4, 5, 8, 9, 16]],
    Fam = dets_utils:family([{b, 2}, {a, 1}, {b, 3}, {a, 0}]),
    MS = dets_utils:msort([3, 1, 2, 1]),
    MKS = dets_utils:mkeysort(1, [{b, 2}, {a, 1}, {a, 0}]),
    MKHit = dets_utils:mkeysearch(a, 1, [{a, 1}, {b, 2}]),
    MKMiss = dets_utils:mkeysearch(z, 1, [{a, 1}]),
    MZ = dets_utils:make_zeros(4),
    DM = dets_utils:debug_mode(),
    {CT, TC, Cmps, Logs, Fam, MS, MKS, MKHit, MKMiss, MZ, DM}.

%% 3. `pg` (32/32) full scopes, groups, monitors, and exit auto-cleanup
test_pg_full_lifecycle() ->
    Ver = pg:version(),
    {ok, _ScopePid} = pg:start_link(w5b_pg_scope),
    {MRef, InitMap} = pg:monitor_scope(w5b_pg_scope),
    Self = self(),
    ok = pg:join(w5b_pg_scope, room1, Self),
    JoinMsg1 = receive {MRef, join, room1, [Self]} -> join1_ok after 500 -> timeout end,
    Worker = spawn(fun() -> receive stop -> ok end end),
    ok = pg:join(w5b_pg_scope, room1, Worker),
    JoinMsg2 = receive {MRef, join, room1, [Worker]} -> join2_ok after 500 -> timeout end,
    Mems1 = length(pg:get_members(w5b_pg_scope, room1)),
    LocalMems1 = length(pg:get_local_members(w5b_pg_scope, room1)),
    Grps1 = pg:which_groups(w5b_pg_scope),
    %% Worker exits -> pg must auto-prune and notify scope monitor!
    Worker ! stop,
    LeaveMsg = receive {MRef, leave, room1, [Worker]} -> leave_auto_ok after 500 -> timeout end,
    Mems2 = length(pg:get_members(w5b_pg_scope, room1)),
    ok = pg:leave(w5b_pg_scope, room1, Self),
    LeaveSelf = receive {MRef, leave, room1, [Self]} -> leave_self_ok after 500 -> timeout end,
    NotJoined = pg:leave(w5b_pg_scope, room1, Self),
    Grps2 = pg:which_groups(w5b_pg_scope),
    Demon1 = pg:demonitor(w5b_pg_scope, MRef),
    {
        Ver, InitMap, JoinMsg1, JoinMsg2, Mems1, LocalMems1, Grps1,
        LeaveMsg, Mems2, LeaveSelf, NotJoined, Grps2, Demon1,
        length(pg:module_info(exports))
    }.

%% 4. `erpc` (33/33) & `rpc` (35/35)
test_erpc_and_rpc() ->
    N = node(),
    Self = self(),
    E1 = erpc:call(N, lists, reverse, [[1, 2, 3]]),
    E2 = erpc:call(N, fun() -> 99 end),
    EThrow = try erpc:call(N, erlang, throw, [boom]) catch throw:boom -> caught_throw end,
    EExit = try erpc:call(N, erlang, exit, [bye]) catch exit:{exception, bye} -> caught_exit end,
    EMulti = erpc:multicall([N], lists, sum, [[10, 20, 30]]),
    Req1 = erpc:send_request(N, lists, seq, [1, 4]),
    EResp1 = erpc:receive_response(Req1),
    Req2 = erpc:send_request(N, erlang, length, [[a, b, c]]),
    {response, EResp2} = erpc:wait_response(Req2, 500),
    RIds0 = erpc:reqids_new(),
    RIds1 = erpc:reqids_add(Req1, lbl1, RIds0),
    RIdsSz = erpc:reqids_size(RIds1),
    ok = erpc:cast(N, erlang, send, [Self, erpc_cast_hi]),
    ECast = receive erpc_cast_hi -> cast_ok after 500 -> timeout end,
    %% rpc
    R1 = rpc:call(N, lists, sort, [[3, 1, 2]]),
    R2 = rpc:block_call(N, lists, sum, [[1, 2, 3, 4]]),
    RBad = case rpc:call(N, erlang, error, [bad_x]) of
        {badrpc, {'EXIT', {bad_x, _}}} -> badrpc_ok;
        {badrpc, {'EXIT', bad_x}} -> badrpc_ok;
        Other -> Other
    end,
    RMulti = rpc:multicall([N], erlang, length, [[x, y]]),
    AKey = rpc:async_call(N, lists, sum, [[5, 6, 7]]),
    RYield = rpc:yield(AKey),
    AKey2 = rpc:async_call(N, lists, reverse, [[a, b]]),
    {value, RNb} = rpc:nb_yield(AKey2, 500),
    RPE = rpc:parallel_eval([{lists, sum, [[1, 2]]}, {erlang, length, [[a, b, c]]}]),
    RPM = rpc:pmap({erlang, abs}, [], [-1, 2, -3]),
    RPI = {rpc:pinfo(Self, message_queue_len), is_list(rpc:pinfo(Self))},
    {
        E1, E2, EThrow, EExit, EMulti, EResp1, EResp2, RIdsSz, ECast,
        R1, R2, RBad, RMulti, RYield, RNb, RPE, RPM, RPI,
        length(erpc:module_info(exports)),
        length(rpc:module_info(exports))
    }.

%% 5. `global` (37/37), `global_group` (33/33), `peer` (25/25)
test_global_group_and_peer() ->
    Self = self(),
    yes = global:register_name(w5b_gname, Self),
    NoDup = global:register_name(w5b_gname, Self),
    SamePid = global:whereis_name(w5b_gname) =:= Self,
    InList = lists:member(w5b_gname, global:registered_names()),
    Self = global:send(w5b_gname, g_ping),
    GotMsg = receive g_ping -> g_ping_ok after 500 -> timeout end,
    yes = global:re_register_name(w5b_gname, Self),
    L1 = global:set_lock({w5b_lock, Self}, [node()], 1),
    L2 = global:del_lock({w5b_lock, Self}, [node()]),
    TransR = global:trans({w5b_tlock, Self}, fun() -> tx_ok end, [node()], 1),
    %% global_group
    GGroups = global_group:global_groups(),
    GOwn = global_group:own_nodes(),
    GConf = global_group:group_configured(),
    GMem = global_group:member(node()),
    GPart = global_group:participant(node()),
    GInGG = lists:member(w5b_gname, global_group:registered_names({node, node()})),
    GSameGG = global_group:whereis_name(w5b_gname) =:= Self,
    global:unregister_name(w5b_gname),
    AfterUnreg = global:whereis_name(w5b_gname),
    ok = global:sync(),
    ok = global_group:sync(),
    %% peer
    PSpec = peer:supervision_child_spec(),
    PR0 = is_list(peer:random_name()),
    PR1 = lists:prefix("w5b-", peer:random_name("w5b")),
    {
        NoDup, SamePid, InList, GotMsg, L1, L2, TransR,
        GGroups, GOwn, GConf, GMem, GPart, GInGG, GSameGG, AfterUnreg,
        PSpec, PR0, PR1,
        length(global:module_info(exports)),
        length(global_group:module_info(exports)),
        length(peer:module_info(exports))
    }.
