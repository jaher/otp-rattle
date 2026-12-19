-module(phase_l_final9_native).
-export([
    test_os_full_and_parity/0,
    test_inet_gethost_native_full/0,
    test_heart_and_slave_parity/0,
    test_sctp_kernel_boundary/0,
    test_erl_ddll_parity/0,
    test_win32reg_linux_parity/0
]).

test_os_full_and_parity() ->
    Type = os:type(),
    Ver = os:version(),
    true = is_list(os:env()),
    true = os:putenv("RATTLE_PHASE_L_VAR", "val99"),
    Got1 = os:getenv("RATTLE_PHASE_L_VAR"),
    InEnv = lists:keyfind("RATTLE_PHASE_L_VAR", 1, os:env()),
    true = os:unsetenv("RATTLE_PHASE_L_VAR"),
    Got2 = os:getenv("RATTLE_PHASE_L_VAR"),
    Got3 = os:getenv("RATTLE_PHASE_L_VAR", "fallback_val"),
    ShFound = is_list(os:find_executable("sh")),
    NoExec = os:find_executable("nonexistent_rattle_bin_xyz_999"),
    PidOk = is_list(os:getpid()),
    ExpCnt = length(os:module_info(exports)),
    {Type, Ver, Got1, InEnv, Got2, Got3, ShFound, NoExec, PidOk, ExpCnt}.

test_inet_gethost_native_full() ->
    {ok, {hostent, Name1, _Al1, inet, 4, Addrs1}} = inet_gethost_native:gethostbyname("localhost"),
    HasLoopback = lists:member({127, 0, 0, 1}, Addrs1),
    NotFound = inet_gethost_native:gethostbyname("nonexistent.invalid"),
    {ok, {hostent, Name2, _Al2, inet, 4, Addrs2}} = inet_gethost_native:gethostbyaddr({127, 0, 0, 1}),
    ExpCnt = length(inet_gethost_native:module_info(exports)),
    {Name1, HasLoopback, NotFound, Name2, Addrs2, ExpCnt}.

test_heart_and_slave_parity() ->
    HeartPre = try heart:get_cmd() of
        Other -> Other
    catch
        error:badarg -> badarg_before_start
    end,
    Slave1 = try slave:start(localhost) of
        S1 -> S1
    catch
        exit:not_alive -> exit_not_alive
    end,
    Slave2 = try slave:start_link(localhost, s1) of
        S2 -> S2
    catch
        exit:not_alive -> exit_not_alive
    end,
    HeartExp = length(heart:module_info(exports)),
    SlaveExp = length(slave:module_info(exports)),
    {HeartPre, Slave1, Slave2, HeartExp, SlaveExp}.

test_sctp_kernel_boundary() ->
    %% Pure RFC 4960 + inet_sctp/inet6_sctp differential parity vs OTP 29.2
    %% (Note: live kernel IPPROTO_SCTP=132 IPv4+IPv6 data exchange is verified in
    %% scripts/test_phase_l_deep.sh; conda OTP 29.2 was built without libsctp-dev.)
    E0 = gen_sctp:error_string(0),
    E1 = gen_sctp:error_string(1),
    E13 = gen_sctp:error_string(13),
    E999 = gen_sctp:error_string(999),
    Ip4 = inet_sctp:translate_ip(loopback),
    S4 = inet_sctp:getserv(80),
    Ip6 = inet6_sctp:translate_ip(loopback),
    S6 = inet6_sctp:getserv(443),
    C1 = length(gen_sctp:module_info(exports)),
    C2 = length(inet_sctp:module_info(exports)),
    C3 = length(inet6_sctp:module_info(exports)),
    {E0, E1, E13, E999, Ip4, S4, Ip6, S6, C1, C2, C3}.

test_erl_ddll_parity() ->
    Loaded = erl_ddll:loaded_drivers(),
    InfoTcp = erl_ddll:info("tcp_inet", processes),
    FNot = erl_ddll:format_error(not_loaded),
    FPerm = erl_ddll:format_error(permanent),
    FLi = erl_ddll:format_error(linked_in_driver),
    UnlTcp = erl_ddll:unload("tcp_inet"),
    NoSuch = erl_ddll:load("/tmp", "no_such_rattle_drv_999"),
    ExpCnt = length(erl_ddll:module_info(exports)),
    {Loaded, InfoTcp, FNot, FPerm, FLi, UnlTcp, NoSuch, ExpCnt}.

test_win32reg_linux_parity() ->
    O = win32reg:open([read]),
    F = win32reg:format_error(enotsup),
    E = win32reg:expand("hello_win32reg"),
    ExpCnt = length(win32reg:module_info(exports)),
    {O, F, E, ExpCnt}.
