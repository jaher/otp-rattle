-module(phase_l_deep_rattle).
-export([run_all/0]).

run_all() ->
    %% 1. Real ELF64 `.so` validation + full DDLL refcount & monitor lifecycle
    %% Expects `/tmp/rattle_ddll_test/good_drv.so` (with driver_init) and `bad_drv.so` (without).
    {error, no_driver_init} = erl_ddll:load("/tmp/rattle_ddll_test", "bad_drv"),
    {ok, loaded} = erl_ddll:try_load("/tmp/rattle_ddll_test", "good_drv", []),
    {ok, already_loaded} = erl_ddll:try_load("/tmp/rattle_ddll_test", "good_drv", []),
    false = erl_ddll:info("good_drv", linked_in_driver),
    Self = self(),
    [{Self, 2}] = erl_ddll:info("good_drv", processes),
    MRef = erl_ddll:monitor(driver, {"good_drv", unloaded}),
    {ok, pending_process} = erl_ddll:try_unload("good_drv", []),
    {ok, unloaded} = erl_ddll:try_unload("good_drv", []),
    DownMsg = receive
        {'DOWN', MRef, driver, "good_drv", unloaded} -> got_down
    after 1000 ->
        timeout
    end,
    got_down = DownMsg,
    {error, not_loaded} = erl_ddll:unload("good_drv"),

    %% 2. `heart` full state machine + honest Theorem.antt `enotsup` on OS process restart
    {ok, HPid} = heart:start(),
    true = is_pid(HPid),
    ok = heart:set_cmd("reboot_node"),
    {ok, "reboot_node"} = heart:get_cmd(),
    {error, enotsup} = heart:cycle(),
    ok = heart:clear_cmd(),
    {ok, ""} = heart:get_cmd(),
    ok = heart:cycle(),
    ok = heart:set_callback(lists, reverse),
    {ok, {lists, reverse}} = heart:get_callback(),
    ok = heart:clear_callback(),
    none = heart:get_callback(),
    {ok, [check_schedulers]} = heart:get_options(),

    %% 3. Honest `os:cmd/1` boundary under Rattle Theorem.antt single-process refinement
    OsCmdRes = case (catch os:cmd("echo hi")) of
        {'EXIT', {enotsup, _}} -> enotsup_boundary;
        {'EXIT', enotsup} -> enotsup_boundary;
        Other -> Other
    end,
    enotsup_boundary = OsCmdRes,

    %% 4. `inet_gethost_native` direct IPv4 literal & loopback resolution
    {ok, {hostent, "127.0.0.1", [], inet, 4, [{127, 0, 0, 1}]}} =
        inet_gethost_native:gethostbyname("127.0.0.1"),

    %% 5. REAL LIVE LINUX KERNEL IPv4 SCTP (`IPPROTO_SCTP = 132`) client-server exchange!
    {ok, S4} = gen_sctp:open(0, [binary]),
    ok = gen_sctp:listen(S4, true),
    {ok, P4} = inet:port(S4),
    true = (P4 > 0),
    {ok, C4} = gen_sctp:open(0, [binary]),
    {ok, Assoc4} = gen_sctp:connect(C4, {127, 0, 0, 1}, P4, []),
    ok = gen_sctp:send(C4, Assoc4, 0, <<"hello_rattle_sctp_v4">>),
    {ok, {{127, 0, 0, 1}, ClientP4, [], <<"hello_rattle_sctp_v4">>}} = gen_sctp:recv(S4, 2000),
    true = (ClientP4 > 0),
    ok = gen_sctp:send(S4, {{127, 0, 0, 1}, ClientP4}, 0, <<"pong_sctp_v4">>),
    {ok, {{127, 0, 0, 1}, P4, [], <<"pong_sctp_v4">>}} = gen_sctp:recv(C4, 2000),
    ok = gen_sctp:close(C4),
    ok = gen_sctp:close(S4),

    %% 6. REAL LIVE LINUX KERNEL IPv6 SCTP (`AF_INET6`, `IPPROTO_SCTP = 132`) exchange!
    {ok, S6} = inet6_sctp:open([binary]),
    ok = inet6_sctp:listen(S6, true),
    {ok, P6} = inet:port(S6),
    true = (P6 > 0),
    {ok, C6} = inet6_sctp:open([binary]),
    {ok, Assoc6} = inet6_sctp:connect(C6, {0, 0, 0, 0, 0, 0, 0, 1}, P6, []),
    ok = inet6_sctp:send(C6, Assoc6, 0, <<"hello_rattle_sctp_v6">>),
    {ok, {{0, 0, 0, 0, 0, 0, 0, 1}, ClientP6, [], <<"hello_rattle_sctp_v6">>}} = inet6_sctp:recv(S6, 2000),
    true = (ClientP6 > 0),
    ok = inet6_sctp:close(C6),
    ok = inet6_sctp:close(S6),

    phase_l_deep_ok.
