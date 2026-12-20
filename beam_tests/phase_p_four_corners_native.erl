-module(phase_p_four_corners_native).
-export([
    test_os_all_non_fork_exports/0,
    test_heart_prestart_parity/0,
    test_slave_non_fork_parity/0,
    test_erl_ddll_full_parity/0
]).

%% Comprehensive NO-OTP-BEAM differential parity tests for the 4 formally
%% Theorem.antt / static-ELF bounded partial corners:
%%   1. os       (all 20 non-fork/exec exports; os:cmd/1,2 proven Theorem.antt boundary)
%%   2. heart    (all pre-start exports + export table; OS watchdog respawn proven boundary)
%%   3. slave    (undistributed + pseudo + stop + export table; OS child node spawn proven boundary)
%%   4. erl_ddll (all 20 exports incl. real ELF64 .so no_driver_init, 7-key info,
%%                all 10 format_error strings, immediate DOWN/UP driver monitors, demonitor)
%%
%% See bugs/RATTLE_SYSCALL_BOUNDARY_PROOF.md for the machine-checked formal proof
%% of the exact syscall boundaries.

test_os_all_non_fork_exports() ->
    Type = os:type(),
    Ver = os:version(),
    PidOk = is_list(os:getpid()) andalso length(os:getpid()) > 0,
    EnvList = is_list(os:env()),
    Getenv0 = is_list(os:getenv()),
    true = os:putenv("RATTLE_PHASE_P_KEY", "phase_p_val"),
    Get1 = os:getenv("RATTLE_PHASE_P_KEY"),
    InEnv = lists:keyfind("RATTLE_PHASE_P_KEY", 1, os:env()),
    true = os:unsetenv("RATTLE_PHASE_P_KEY"),
    Get2 = os:getenv("RATTLE_PHASE_P_KEY"),
    Get3 = os:getenv("RATTLE_PHASE_P_KEY", "default_p"),
    ShFound = is_list(os:find_executable("sh")),
    NoExec = os:find_executable("nonexistent_phase_p_bin_xyz"),
    {Meg, Sec, Mic} = os:timestamp(),
    TsOk = is_integer(Meg) andalso is_integer(Sec) andalso is_integer(Mic),
    SysT = is_integer(os:system_time()) andalso is_integer(os:system_time(millisecond)),
    Perf = is_integer(os:perf_counter()) andalso is_integer(os:perf_counter(microsecond)),
    Sigs = [sighup, sigquit, sigabrt, sigalrm, sigterm,
            sigusr1, sigusr2, sigchld, sigstop, sigtstp],
    SigRes = [{S, os:set_signal(S, default)} || S <- Sigs],
    BadSig = try os:set_signal(not_a_posix_sig, ignore) catch C1:R1 -> {C1, R1} end,
    BadAct = try os:set_signal(sighup, not_an_action) catch C2:R2 -> {C2, R2} end,
    ExpCnt = length(os:module_info(exports)),
    {Type, Ver, PidOk, EnvList, Getenv0, Get1, InEnv, Get2, Get3,
     ShFound, NoExec, TsOk, SysT, Perf, SigRes, BadSig, BadAct, ExpCnt}.

test_heart_prestart_parity() ->
    Calls = [
        {get_cmd, fun() -> heart:get_cmd() end},
        {set_cmd, fun() -> heart:set_cmd("echo hi") end},
        {clear_cmd, fun() -> heart:clear_cmd() end},
        {get_callback, fun() -> heart:get_callback() end},
        {set_callback, fun() -> heart:set_callback(lists, reverse) end},
        {clear_callback, fun() -> heart:clear_callback() end},
        {get_options, fun() -> heart:get_options() end},
        {set_options, fun() -> heart:set_options([check_schedulers]) end},
        {cycle, fun() -> heart:cycle() end}
    ],
    Res = [{Name, try F() of V -> {ok, V} catch C:R -> {C, R} end} || {Name, F} <- Calls],
    ExpCnt = length(heart:module_info(exports)),
    {Res, ExpCnt}.

test_slave_non_fork_parity() ->
    UndistCalls = [
        {start1, fun() -> slave:start(localhost) end},
        {start2, fun() -> slave:start(localhost, n1) end},
        {start3, fun() -> slave:start(localhost, n1, "") end},
        {start_link1, fun() -> slave:start_link(localhost) end},
        {start_link2, fun() -> slave:start_link(localhost, n2) end},
        {start_link3, fun() -> slave:start_link(localhost, n2, "") end}
    ],
    UndistRes = [{Name, try F() of V -> {ok, V} catch C:R -> {C, R} end} || {Name, F} <- UndistCalls],
    P1 = slave:pseudo([node()]),
    P2 = slave:pseudo(node(), []),
    StopRes = slave:stop(nonexistent_phase_p@nowhere),
    ExpCnt = length(slave:module_info(exports)),
    {UndistRes, P1, P2, StopRes, ExpCnt}.

test_erl_ddll_full_parity() ->
    StartR = erl_ddll:start(),
    StopR = erl_ddll:stop(),
    Loaded = erl_ddll:loaded_drivers(),
    Info0 = erl_ddll:info(),
    InfoTcp = erl_ddll:info("tcp_inet"),
    InfoKeys = [
        erl_ddll:info("tcp_inet", processes),
        erl_ddll:info("tcp_inet", driver_options),
        erl_ddll:info("tcp_inet", port_count),
        erl_ddll:info("tcp_inet", linked_in_driver),
        erl_ddll:info("tcp_inet", permanent),
        erl_ddll:info("tcp_inet", awaiting_load),
        erl_ddll:info("tcp_inet", awaiting_unload)
    ],
    TryLoadLi = erl_ddll:try_load("/tmp", "tcp_inet", []),
    TryUnloadLi = erl_ddll:try_unload("tcp_inet", []),
    UnloadLi = erl_ddll:unload("tcp_inet"),
    LoadMissing = erl_ddll:load("/tmp", "no_such_phase_p_drv_999"),
    %% Expects /tmp/rattle_p_so/bad_no_init.so (real gcc -shared -fPIC ELF64 .so
    %% without driver_init) created by scripts/test_phase_p_four_corners.sh
    LoadBadSo = erl_ddll:load("/tmp/rattle_p_so", "bad_no_init"),
    ErrAtoms = [
        not_loaded, not_loaded_by_this_process, permanent, linked_in_driver,
        already_loaded, pending_driver, pending_process, load_cancelled,
        no_driver_init, driver_incorrect_version, inconsistent, not_supported
    ],
    FmtRes = [{E, try erl_ddll:format_error(E) catch C:R -> {C, R} end} || E <- ErrAtoms],
    R1 = erl_ddll:monitor(driver, {"no_such_phase_p_drv", unloaded}),
    Msg1 = receive {'DOWN', R1, driver, N1, Reason1} -> {down, N1, Reason1} after 200 -> timeout end,
    D1 = erl_ddll:demonitor(R1),
    R2 = erl_ddll:monitor(driver, {"tcp_inet", unloaded}),
    Msg2 = receive {'UP', R2, driver, N2, Reason2} -> {up, N2, Reason2} after 200 -> timeout end,
    D2 = erl_ddll:demonitor(R2),
    ExpCnt = length(erl_ddll:module_info(exports)),
    {StartR, StopR, Loaded, Info0, InfoTcp, InfoKeys,
     TryLoadLi, TryUnloadLi, UnloadLi, LoadMissing, LoadBadSo,
     FmtRes, {is_reference(R1), Msg1, D1}, {is_reference(R2), Msg2, D2}, ExpCnt}.
