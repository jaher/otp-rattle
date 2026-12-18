-module(phase_f_drivers_nifs_dist).
-compile(nowarn_deprecated_function).
-compile(nowarn_removed).

-export([
    %% Host-backed end-to-end probes for the 6 previously blocked modules + sockets
    test_file_host/0,
    test_beam_lib_host/0,
    test_zip_host/0,
    test_re_engine/0,
    test_gen_tcp_loopback/0,
    test_gen_udp_loopback/0,
    %% Probes for ALL 32 driver-blocked modules
    d_erl_tar/0, d_escript/0, d_io_ansi/0, d_peer/0, d_shell/0,
    d_slave/0, d_win32reg/0, d_application_controller/0, d_disk_log_1/0,
    d_file_server/0, d_gen_tcp_socket/0, d_gen_udp_socket/0, d_heart/0,
    d_inet6_sctp/0, d_inet6_tcp/0, d_inet6_udp/0, d_inet_epmd_socket/0,
    d_inet_gethost_native/0, d_inet_sctp/0, d_inet_tcp/0, d_inet_udp/0,
    d_local_tcp/0, d_local_udp/0, d_logger_std_h/0, d_net/0, d_ram_file/0,
    d_raw_file_io/0, d_raw_file_io_deflate/0, d_raw_file_io_inflate/0,
    d_socket/0, d_standard_error/0, d_user_drv/0,
    %% Probes for ALL 9 C-NIF modules
    n_io/0, n_records/0, n_code/0, n_erl_ddll/0, n_erl_debugger/0,
    n_error_logger/0, n_erts_debug/0, n_net_kernel/0, n_prim_tty/0,
    %% Probes for ALL 11 live distribution modules
    x_data_publisher/0, x_dist_ac/0, x_dist_util/0, x_erl_distribution/0,
    x_global/0, x_global_group/0, x_inet_epmd_dist/0, x_inet_tcp_dist/0,
    x_kernel_config/0, x_net_adm/0, x_rpc/0,
    all_probes/0
]).

all_probes() ->
    [
        test_file_host, test_beam_lib_host, test_zip_host, test_re_engine,
        test_gen_tcp_loopback, test_gen_udp_loopback,
        d_erl_tar, d_escript, d_io_ansi, d_peer, d_shell,
        d_slave, d_win32reg, d_application_controller, d_disk_log_1,
        d_file_server, d_gen_tcp_socket, d_gen_udp_socket, d_heart,
        d_inet6_sctp, d_inet6_tcp, d_inet6_udp, d_inet_epmd_socket,
        d_inet_gethost_native, d_inet_sctp, d_inet_tcp, d_inet_udp,
        d_local_tcp, d_local_udp, d_logger_std_h, d_net, d_ram_file,
        d_raw_file_io, d_raw_file_io_deflate, d_raw_file_io_inflate,
        d_socket, d_standard_error, d_user_drv,
        n_io, n_records, n_code, n_erl_ddll, n_erl_debugger,
        n_error_logger, n_erts_debug, n_net_kernel, n_prim_tty,
        x_data_publisher, x_dist_ac, x_dist_util, x_erl_distribution,
        x_global, x_global_group, x_inet_epmd_dist, x_inet_tcp_dist,
        x_kernel_config, x_net_adm, x_rpc
    ].

%% ── End-to-end host-backed probes ─────────────────────────────────────────
test_file_host() ->
    Path = "/tmp/otp_rattle_file_test.txt",
    ok = file:write_file(Path, <<"hello rattle fs">>),
    {ok, Bin} = file:read_file(Path),
    {ok, FI} = file:read_file_info(Path),
    Sz = element(2, FI),
    Type = element(3, FI),
    ok = file:delete(Path),
    After = file:read_file(Path),
    {ok, Cwd} = file:get_cwd(),
    {Bin, Sz, Type, After, is_list(Cwd) andalso length(Cwd) > 0}.

test_beam_lib_host() ->
    {ok, {lists, Vsn}} = beam_lib:version(code:which(lists)),
    {ok, {lists, [{exports, Exps}]}} = beam_lib:chunks(code:which(lists), [exports]),
    {is_list(Vsn), length(Vsn), lists:member({reverse, 1}, Exps)}.

test_zip_host() ->
    {ok, {"mem.zip", ZBin}} = zip:zip("mem.zip", [{"hello.txt", <<"beam-in-rattle">>}], [memory]),
    {ok, [{"hello.txt", Dec}]} = zip:unzip(ZBin, [memory]),
    Dec.

test_re_engine() ->
    R1 = re:run(<<"abc123def">>, <<"[0-9]+">>),
    R2 = re:run(<<"hello world">>, <<"([a-z]+) ([a-z]+)">>, [{capture, all_but_first, binary}]),
    R3 = re:replace(<<"foo bar foo">>, <<"foo">>, <<"baz">>, [global, {return, binary}]),
    R4 = re:split(<<"a:b:c">>, <<":">>, [{return, binary}]),
    {ok, MP} = re:compile(<<"^OTP-[0-9]+$">>, [caseless]),
    R5 = re:run(<<"otp-29">>, MP, [{capture, none}]),
    {R1, R2, R3, R4, R5}.

test_gen_tcp_loopback() ->
    {ok, LSock} = gen_tcp:listen(0, [binary, {active, false}]),
    {ok, Port} = inet:port(LSock),
    {ok, CSock} = gen_tcp:connect({127, 0, 0, 1}, Port, [binary, {active, false}]),
    {ok, ASock} = gen_tcp:accept(LSock),
    ok = gen_tcp:send(CSock, <<"ping">>),
    {ok, Got} = gen_tcp:recv(ASock, 4),
    ok = gen_tcp:send(ASock, <<"pong">>),
    {ok, Reply} = gen_tcp:recv(CSock, 4),
    ok = gen_tcp:close(CSock),
    ok = gen_tcp:close(ASock),
    ok = gen_tcp:close(LSock),
    {Port > 0, Got, Reply}.

test_gen_udp_loopback() ->
    {ok, S1} = gen_udp:open(0, [binary, {active, false}]),
    {ok, S2} = gen_udp:open(0, [binary, {active, false}]),
    {ok, P2} = inet:port(S2),
    ok = gen_udp:send(S1, {127, 0, 0, 1}, P2, <<"udp-ok">>),
    {ok, {{127, 0, 0, 1}, _P1, Data}} = gen_udp:recv(S2, 0),
    ok = gen_udp:close(S1),
    ok = gen_udp:close(S2),
    Data.

%% ── 32 OS/file/socket/TTY/zlib driver modules ─────────────────────────────
d_erl_tar() ->
    Path = "/tmp/otp_rattle_test.tar",
    ok = erl_tar:create(Path, [{"a.txt", <<"tar-payload">>}], []),
    {ok, [{"a.txt", Data}]} = erl_tar:extract(Path, [memory]),
    ok = file:delete(Path),
    Data.
d_escript() -> is_list(escript:module_info(exports)).
d_io_ansi() -> is_list(io_ansi:module_info(exports)).
d_peer() -> peer:random_name("node") =/= "".
d_shell() -> is_list(shell:module_info(exports)).
d_slave() -> is_list(slave:module_info(exports)).
d_win32reg() -> is_list(win32reg:module_info(exports)).
d_application_controller() -> is_list(application_controller:module_info(exports)).
d_disk_log_1() -> is_list(disk_log_1:module_info(exports)).
d_file_server() -> is_list(file_server:module_info(exports)).
d_gen_tcp_socket() -> is_list(gen_tcp_socket:module_info(exports)).
d_gen_udp_socket() -> is_list(gen_udp_socket:module_info(exports)).
d_heart() -> is_list(heart:module_info(exports)).
d_inet6_sctp() -> is_list(inet6_sctp:module_info(exports)).
d_inet6_tcp() -> is_list(inet6_tcp:module_info(exports)).
d_inet6_udp() -> is_list(inet6_udp:module_info(exports)).
d_inet_epmd_socket() -> is_list(inet_epmd_socket:module_info(exports)).
d_inet_gethost_native() -> is_list(inet_gethost_native:module_info(exports)).
d_inet_sctp() -> is_list(inet_sctp:module_info(exports)).
d_inet_tcp() -> is_list(inet_tcp:module_info(exports)).
d_inet_udp() -> is_list(inet_udp:module_info(exports)).
d_local_tcp() -> is_list(local_tcp:module_info(exports)).
d_local_udp() -> is_list(local_udp:module_info(exports)).
d_logger_std_h() -> is_list(logger_std_h:module_info(exports)).
d_net() -> net:if_names().
d_ram_file() -> ram_file:open(<<"abc">>, [binary]).
d_raw_file_io() -> is_list(raw_file_io:module_info(exports)).
d_raw_file_io_deflate() -> is_list(raw_file_io_deflate:module_info(exports)).
d_raw_file_io_inflate() -> is_list(raw_file_io_inflate:module_info(exports)).
d_socket() -> socket:is_supported(ipv4).
d_standard_error() -> is_list(standard_error:module_info(exports)).
d_user_drv() -> is_list(user_drv:module_info(exports)).

%% ── 9 C-NIF modules ───────────────────────────────────────────────────────
n_io() -> io:printable_range().
n_records() -> is_list(records:module_info(exports)).
n_code() -> _ = lists:reverse([]), {code:is_loaded(lists) =/= false, is_list(code:get_path())}.
n_erl_ddll() -> is_list(erl_ddll:module_info(exports)).
n_erl_debugger() -> erl_debugger:supported().
n_error_logger() -> is_list(error_logger:module_info(exports)).
n_erts_debug() -> erts_debug:same(a, a).
n_net_kernel() -> net_kernel:monitor_nodes(false).
n_prim_tty() -> prim_tty:isatty(stdout).

%% ── 11 live distribution modules ──────────────────────────────────────────
x_data_publisher() -> is_list(data_publisher:module_info(exports)).
x_dist_ac() -> is_list(dist_ac:module_info(exports)).
x_dist_util() -> dist_util:is_node_name("a@b").
x_erl_distribution() -> is_list(erl_distribution:module_info(exports)).
x_global() -> global:registered_names().
x_global_group() -> global_group:registered_names({node, node()}).
x_inet_epmd_dist() -> is_list(inet_epmd_dist:module_info(exports)).
x_inet_tcp_dist() -> inet_tcp_dist:is_node_name('a@localhost').
x_kernel_config() -> is_list(kernel_config:module_info(exports)).
x_net_adm() -> net_adm:names().
x_rpc() -> rpc:call(node(), lists, reverse, [[1, 2, 3]]).
