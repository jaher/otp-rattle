-module(phase_j_wave5c1_native).
-export([
    test_net_and_inet_db/0,
    test_inet_full_api/0,
    test_gen_tcp_and_inet_tcp/0,
    test_gen_udp_and_inet_udp/0,
    test_ipv6_local_and_boot_server/0
]).

%% 1. `net` (22/22) + `inet_db` (86/86)
test_net_and_inet_db() ->
    {ok, Host} = net:gethostname(),
    {ok, Ifs} = net:if_names(),
    {ok, LoIdx} = net:if_name2index("lo"),
    {ok, LoName} = net:if_index2name(LoIdx),
    {ok, Addrs} = net:getaddrinfo("127.0.0.1"),
    R1 = net:call(node(), lists, reverse, [[1, 2, 3]]),
    %% inet_db
    Eq1 = inet_db:eq_domains("Rattle.Test.", "rattle.test"),
    Eq2 = inet_db:eq_domains("a.com", "b.com"),
    Low = inet_db:tolower("AbC.DeF"),
    Mods = {inet_db:tcp_module(), inet_db:udp_module(), inet_db:sctp_module()},
    ResOpts = {inet_db:res_option(timeout), inet_db:res_option(retry), inet_db:res_option(recurse)},
    ok = inet_db:add_host({127, 0, 0, 77}, ["w5c1.test"]),
    {ok, Hostent} = inet_hosts:gethostbyname("w5c1.test"),
    ok = inet_db:del_host({127, 0, 0, 77}),
    AfterDel = inet_hosts:gethostbyname("w5c1.test"),
    {
        is_list(Host) andalso length(Host) > 0,
        is_list(Ifs) andalso length(Ifs) > 0,
        LoName,
        length(Addrs) >= 1,
        R1,
        Eq1, Eq2, Low, Mods, ResOpts, Hostent, AfterDel,
        erlang:process_info(self(), status),
        length(net:module_info(exports)),
        length(inet_db:module_info(exports))
    }.

%% 2. `inet` (99/99 — promoted PARTIAL -> FULL!)
test_inet_full_api() ->
    PA1 = inet:parse_address("192.168.1.42"),
    PA2 = inet:parse_address("::1"),
    PS1 = inet:parse_strict_address("10.0.0.1"),
    PV4 = inet:parse_ipv4_address("127.0.0.1"),
    PV6 = inet:parse_ipv6_address("2001:db8::1"),
    NT1 = inet:ntoa({192, 168, 1, 42}),
    NT2 = inet:ntoa({0, 0, 0, 0, 0, 0, 0, 1}),
    IsIP = {
        inet:is_ip_address({127, 0, 0, 1}),
        inet:is_ipv4_address({127, 0, 0, 1}),
        inet:is_ipv6_address({0, 0, 0, 0, 0, 0, 0, 1}),
        inet:is_ip_address(not_an_ip)
    },
    Mapped = {
        inet:ipv4_mapped_ipv6_address({127, 0, 0, 1}),
        inet:ipv4_mapped_ipv6_address({0, 0, 0, 0, 0, 65535, 32512, 1})
    },
    Trans = {
        inet:translate_ip(any, inet),
        inet:translate_ip(loopback, inet),
        inet:translate_ip(any, inet6),
        inet:translate_ip(loopback, inet6)
    },
    FE = {inet:format_error(enoent), inet:format_error(closed)},
    BE = inet:inet_backend(),
    Stats = inet:stats(),
    OptsLen = length(inet:options()),
    GA = inet:getaddr("127.0.0.1", inet),
    GAs = inet:getaddrs("127.0.0.1", inet),
    {ok, HName} = inet:gethostname(),
    {
        PA1, PA2, PS1, PV4, PV6, NT1, NT2, IsIP, Mapped, Trans,
        FE, BE, Stats, OptsLen, GA, GAs, is_list(HName),
        length(inet:module_info(exports))
    }.

%% 3. `gen_tcp` (14/14 — promoted PARTIAL -> FULL!) + `inet_tcp` (23/23)
test_gen_tcp_and_inet_tcp() ->
    %% Real host Linux BSD TCP loopback via gen_tcp
    {ok, LS} = gen_tcp:listen(0, [binary, {active, false}]),
    {ok, Port} = inet:port(LS),
    {ok, CS} = gen_tcp:connect({127, 0, 0, 1}, Port, [binary, {active, false}]),
    {ok, AS} = gen_tcp:accept(LS),
    {ok, {{127, 0, 0, 1}, CPort}} = inet:sockname(CS),
    {ok, {{127, 0, 0, 1}, APeerPort}} = inet:peername(AS),
    ok = gen_tcp:send(CS, <<"w5c1-tcp">>),
    {ok, D1} = gen_tcp:recv(AS, 8),
    ok = gen_tcp:close(CS),
    ok = gen_tcp:close(AS),
    ok = gen_tcp:close(LS),
    %% Real host Linux BSD TCP loopback via inet_tcp
    {ok, L2} = inet_tcp:listen(0, [binary, {active, false}]),
    {ok, P2} = inet:port(L2),
    {ok, C2} = inet_tcp:connect({127, 0, 0, 1}, P2, [binary, {active, false}]),
    {ok, A2} = inet_tcp:accept(L2),
    ok = inet_tcp:send(C2, <<"itcp2">>),
    {ok, D2} = inet_tcp:recv(A2, 5),
    ok = inet_tcp:close(C2),
    ok = inet_tcp:close(A2),
    ok = inet_tcp:close(L2),
    Fam = inet_tcp:family(),
    Mask = inet_tcp:mask({255, 255, 255, 0}, {192, 168, 1, 42}),
    Serv = inet_tcp:getserv(80),
    {
        CPort =:= APeerPort, D1, D2, Fam, Mask, Serv,
        length(gen_tcp:module_info(exports)),
        length(inet_tcp:module_info(exports))
    }.

%% 4. `gen_udp` (13/13 — promoted PARTIAL -> FULL!) + `inet_udp` (15/15)
test_gen_udp_and_inet_udp() ->
    %% Real host Linux BSD UDP loopback via gen_udp
    {ok, U1} = gen_udp:open(0, [binary, {active, false}]),
    {ok, U2} = gen_udp:open(0, [binary, {active, false}]),
    {ok, P2} = inet:port(U2),
    ok = gen_udp:send(U1, {127, 0, 0, 1}, P2, <<"w5c1-udp">>),
    {ok, {{127, 0, 0, 1}, _, D1}} = gen_udp:recv(U2, 0),
    ok = gen_udp:close(U1),
    ok = gen_udp:close(U2),
    %% Real host Linux BSD UDP loopback via inet_udp
    {ok, I1} = inet_udp:open(0, [binary, {active, false}]),
    {ok, I2} = inet_udp:open(0, [binary, {active, false}]),
    {ok, IP2} = inet:port(I2),
    ok = inet_udp:send(I1, {127, 0, 0, 1}, IP2, <<"iudp2">>),
    {ok, {{127, 0, 0, 1}, _, D2}} = inet_udp:recv(I2, 0),
    ok = inet_udp:close(I1),
    ok = inet_udp:close(I2),
    {
        D1, D2, inet_udp:translate_ip(loopback), inet_udp:getserv(53),
        length(gen_udp:module_info(exports)),
        length(inet_udp:module_info(exports))
    }.

%% 5. `inet6_tcp` (23), `inet6_udp` (15), `local_tcp` (20), `local_udp` (14), `erl_boot_server` (18)
test_ipv6_local_and_boot_server() ->
    V6T = {
        inet6_tcp:family(),
        inet6_tcp:translate_ip(loopback),
        inet6_tcp:mask({65535, 65535, 0, 0, 0, 0, 0, 0}, {8193, 3512, 1, 2, 3, 4, 5, 6}),
        inet6_tcp:getserv(443)
    },
    V6U = {inet6_udp:translate_ip(loopback), inet6_udp:getserv(80)},
    LT = {local_tcp:translate_ip({local, <<"/tmp/a">>}), local_tcp:getserv(0)},
    LU = {local_udp:translate_ip({local, <<"/tmp/b">>}), local_udp:getserv(0)},
    {
        V6T, V6U, LT, LU,
        length(inet6_tcp:module_info(exports)),
        length(inet6_udp:module_info(exports)),
        length(local_tcp:module_info(exports)),
        length(local_udp:module_info(exports)),
        length(erl_boot_server:module_info(exports))
    }.
