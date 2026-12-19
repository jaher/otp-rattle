-module(phase_j_wave5c2_native).
-export([
    test_socket_stream_and_dgram/0,
    test_gen_tcp_and_udp_socket/0,
    test_dist_transports_and_epmd/0,
    test_dist_util_and_dist_ac/0,
    test_net_adm_and_net_kernel/0
]).

%% 1. `socket` (99/99) stream + dgram + introspection
test_socket_stream_and_dgram() ->
    Sup4 = socket:is_supported(ipv4),
    Sup6 = socket:is_supported(ipv6),
    {ok, SL} = socket:open(inet, stream, tcp),
    Kind = socket:which_socket_kind(SL),
    ok = socket:bind(SL, #{family => inet, addr => {127, 0, 0, 1}, port => 0}),
    {ok, #{port := Port}} = socket:sockname(SL),
    ok = socket:listen(SL),
    {ok, SC} = socket:open(inet, stream, tcp),
    ok = socket:connect(SC, #{family => inet, addr => {127, 0, 0, 1}, port => Port}),
    {ok, SA} = socket:accept(SL),
    ok = socket:send(SC, <<"w5c2-sock">>),
    {ok, Data} = socket:recv(SA, 9),
    ok = socket:close(SC),
    ok = socket:close(SA),
    ok = socket:close(SL),
    {Sup4, Sup6, Kind, Data, length(socket:module_info(exports))}.

%% 2. `gen_tcp_socket` (29/29) & `gen_udp_socket` (25/25)
test_gen_tcp_and_udp_socket() ->
    CBT = gen_tcp_socket:callback_mode(),
    CBU = gen_udp_socket:callback_mode(),
    {
        CBT, CBU,
        is_list(gen_tcp_socket:which_sockets()),
        is_list(gen_udp_socket:which_sockets()),
        length(gen_tcp_socket:module_info(exports)),
        length(gen_udp_socket:module_info(exports))
    }.

%% 3. `inet_tcp_dist` (30), `inet6_tcp_dist` (10), `inet_epmd_dist` (25),
%%    `inet_epmd_socket` (11), `erl_epmd` (20)
test_dist_transports_and_epmd() ->
    T1 = inet_tcp_dist:is_node_name('a@localhost'),
    T2 = inet_tcp_dist:is_node_name('badname'),
    T3 = inet_tcp_dist:nodelay(),
    T4 = inet_tcp_dist:select('a@localhost'),
    T6 = {inet6_tcp_dist:is_node_name('a@localhost'), inet6_tcp_dist:select('a@localhost')},
    ED = {inet_epmd_dist:nodelay(), inet_epmd_dist:check_ip(inet_tcp, {127, 0, 0, 1})},
    ES = inet_epmd_socket:supported(),
    {ok, _EpmdSt} = erl_epmd:init([]),
    {
        T1, T2, T3, T4, T6, ED, ES,
        length(inet_tcp_dist:module_info(exports)),
        length(inet6_tcp_dist:module_info(exports)),
        length(inet_epmd_dist:module_info(exports)),
        length(inet_epmd_socket:module_info(exports)),
        length(erl_epmd:module_info(exports))
    }.

%% 4. `dist_util` (14) & `dist_ac` (14)
test_dist_util_and_dist_ac() ->
    N1 = dist_util:is_node_name("a@b"),
    N2 = dist_util:is_node_name("nope"),
    S1 = dist_util:split_node("alice@host1"),
    S2 = dist_util:split_node("justhost"),
    {ok, _AcSt} = dist_ac:init([]),
    {
        N1, N2, S1, S2,
        length(dist_util:module_info(exports)),
        length(dist_ac:module_info(exports))
    }.

%% 5. `net_adm` (11 — promoted PARTIAL -> FULL!) & `net_kernel` (45 — promoted PARTIAL -> FULL!)
test_net_adm_and_net_kernel() ->
    LH = net_adm:localhost(),
    PNon = net_adm:ping('nobody@localhost'),
    NKT = net_kernel:get_net_ticktime(),
    EMod = net_kernel:epmd_module(),
    St0 = net_kernel:get_state(),
    LN0 = net_kernel:longnames(),
    DF = net_kernel:dflag_unicode_io(self()),
    CT = net_kernel:connecttime(),
    ok = net_kernel:monitor_nodes(false),
    {
        is_list(LH) andalso length(LH) > 0,
        PNon, NKT, EMod, St0, LN0, DF, CT,
        length(net_adm:module_info(exports)),
        length(net_kernel:module_info(exports))
    }.
