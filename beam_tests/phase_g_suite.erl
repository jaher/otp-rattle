-module(phase_g_suite).
-compile(nowarn_deprecated_function).
-compile(nowarn_removed).
-compile(nowarn_deprecated_catch).

-export([
    g_zstd/0,
    g_ram_file/0,
    g_file_deep/0,
    g_raw_file_io/0,
    g_raw_file_io_list/0,
    g_raw_file_io_compressed/0,
    g_file_server/0,
    g_records/0,
    g_seq_trace/0,
    g_trace/0,
    g_io_ansi/0,
    g_prim_tty/0,
    g_prim_tty_sighandler/0,
    g_net/0,
    g_socket/0,
    g_inet_tcp/0,
    g_inet_udp/0,
    g_inet6_tcp/0,
    g_inet6_udp/0,
    g_local_tcp/0,
    g_local_udp/0,
    g_inet_db/0,
    g_inet_hosts/0,
    g_inet_config/0,
    g_dets_live/0,
    g_disk_log_live/0,
    g_wrap_log_reader/0,
    g_logger_backend/0,
    g_logger_simple_h/0,
    g_logger_std_h/0,
    g_logger_h_common/0,
    g_error_logger/0,
    g_application_controller/0,
    g_kernel_config/0,
    g_kernel/0,
    g_net_adm/0,
    g_global/0,
    g_global_group/0,
    g_erl_distribution/0,
    g_inet_epmd_dist/0,
    g_inet_epmd_socket/0,
    g_data_publisher/0,
    g_dist_ac/0,
    g_erl_reply/0,
    g_gen_tcp_socket/0,
    g_gen_udp_socket/0,
    g_two_node_dist_rattle/0,
    all_diff_probes/0
]).

all_diff_probes() ->
    [
        g_zstd, g_ram_file, g_file_deep, g_raw_file_io, g_raw_file_io_list,
        g_raw_file_io_compressed, g_file_server, g_records, g_seq_trace, g_trace,
        g_io_ansi, g_prim_tty, g_prim_tty_sighandler, g_net, g_socket,
        g_inet_tcp, g_inet_udp, g_inet6_tcp, g_inet6_udp, g_local_tcp, g_local_udp,
        g_inet_db, g_inet_hosts, g_inet_config, g_dets_live, g_disk_log_live,
        g_wrap_log_reader, g_logger_backend, g_logger_simple_h, g_logger_std_h,
        g_logger_h_common, g_error_logger, g_application_controller, g_kernel_config,
        g_kernel, g_net_adm, g_global, g_global_group, g_erl_distribution,
        g_inet_epmd_dist, g_inet_epmd_socket, g_data_publisher, g_dist_ac,
        g_erl_reply, g_gen_tcp_socket, g_gen_udp_socket
    ].

%% ── 1. Pure-Rattle RFC 8878 Zstandard (incl. real libzstd compressed block!) ─
g_zstd() ->
    D1 = iolist_to_binary(zstd:decompress(zstd:compress(<<"hello beam zstd">>))),
    Rep = binary:copy(<<"A">>, 64),
    D2 = iolist_to_binary(zstd:decompress(zstd:compress(Rep))),
    %% Real OTP 29.2 libzstd Compressed_Block frame for <<"hello world hello world">>
    RealLibZstdFrame = <<40,181,47,253,32,23,149,0,0,96,104,101,108,108,111,32,
                         119,111,114,108,100,32,1,0,55,74,18>>,
    D3 = iolist_to_binary(zstd:decompress(RealLibZstdFrame)),
    {ok, Hdr} = zstd:get_frame_header(RealLibZstdFrame),
    {ok, CC} = zstd:context(compress),
    {continue, _} = zstd:stream(CC, <<"part1-">>),
    {done, SComp} = zstd:finish(CC, <<"part2">>),
    ok = zstd:close(CC),
    D4 = iolist_to_binary(zstd:decompress(SComp)),
    {D1, D2 =:= Rep, D3, maps:get(frameContentSize, Hdr), maps:get(frameType, Hdr), D4}.

%% ── 2. Pure-Rattle `ram_file` ────────────────────────────────────────────────
g_ram_file() ->
    {ok, F} = ram_file:open(<<"abcdef">>, [binary, read, write]),
    {ok, <<"ab">>} = ram_file:read(F, 2),
    ok = ram_file:write(F, <<"XY">>),
    {ok, 0} = ram_file:position(F, bof),
    {ok, <<"abXYef">>} = ram_file:get_file(F),
    {ok, 6} = ram_file:get_size(F),
    ok = ram_file:pwrite(F, 4, <<"ZZ">>),
    {ok, <<"ZZ">>} = ram_file:pread(F, 4, 2),
    {ok, 4} = ram_file:position(F, 4),
    ok = ram_file:truncate(F),
    {ok, 4} = ram_file:get_size(F),
    {ok, Final} = ram_file:get_file(F),
    ok = ram_file:close(F),
    Final.

%% ── 3. Deepened host `file` (`getdents64` list_dir, pread/pwrite, truncate, read_line)
g_file_deep() ->
    Path = "/tmp/otp_rattle_g_deep.txt",
    ok = file:write_file(Path, <<"line1\nline2\n">>),
    {ok, Entries} = file:list_dir("/tmp"),
    HasIt = lists:member("otp_rattle_g_deep.txt", Entries),
    {ok, Fd} = file:open(Path, [read, write, binary]),
    {ok, L1} = file:read_line(Fd),
    {ok, L2} = file:read_line(Fd),
    eof = file:read_line(Fd),
    ok = file:pwrite(Fd, 0, <<"LINE1">>),
    {ok, [P1, P2]} = file:pread(Fd, [{0, 5}, {6, 5}]),
    {ok, 5} = file:position(Fd, 5),
    ok = file:truncate(Fd),
    ok = file:close(Fd),
    {ok, After} = file:read_file(Path),
    ok = file:delete(Path),
    {HasIt, L1, L2, P1, P2, After}.

%% ── 4-6. Unmodified `raw_file_io`, `raw_file_io_list`, `raw_file_io_compressed/deflate/inflate`
g_raw_file_io() ->
    Path = "/tmp/otp_rattle_g_raw.bin",
    ok = file:write_file(Path, <<"raw-binary-io">>),
    {ok, Fd} = raw_file_io:open(Path, [read, binary]),
    {ok, Chunk} = file:read(Fd, 100),
    ok = file:close(Fd),
    ok = file:delete(Path),
    Chunk.

g_raw_file_io_list() ->
    Path = "/tmp/otp_rattle_g_rawlist.txt",
    ok = file:write_file(Path, <<"hello list">>),
    {ok, Fd} = raw_file_io:open(Path, [read]),
    {ok, Str} = file:read(Fd, 5),
    ok = file:close(Fd),
    ok = file:delete(Path),
    Str.

g_raw_file_io_compressed() ->
    Path = "/tmp/otp_rattle_g_comp.gz",
    {ok, W} = raw_file_io:open(Path, [write, compressed, binary]),
    ok = file:write(W, <<"gzip via raw_file_io_deflate + inflate">>),
    ok = file:close(W),
    {ok, R} = raw_file_io:open(Path, [read, compressed, binary]),
    {ok, Data} = file:read(R, 100),
    ok = file:close(R),
    ok = file:delete(Path),
    Data.

%% ── 7. Unmodified `file_server` ──────────────────────────────────────────────
g_file_server() ->
    case whereis(file_server_2) of
        undefined -> {ok, _} = file_server:start_link();
        _ -> ok
    end,
    Path = "/tmp/otp_rattle_g_fsrv.txt",
    ok = gen_server:call(file_server_2, {write_file, Path, <<"from-file-server">>}),
    {ok, Bin} = gen_server:call(file_server_2, {read_file, Path}),
    ok = gen_server:call(file_server_2, {delete, Path}),
    {Bin, file_server:format_error(enoent)}.

%% ── 8. OTP 29 Native `records` ───────────────────────────────────────────────
g_records() ->
    R0 = records:create(demo_m, point, [{x, 10}, {y, 20}], #{is_exported => true}),
    R1 = records:update(R0, demo_m, point, #{x => 99}),
    {records:get_module(R0), records:get_name(R0), records:is_exported(R0),
     records:get_field_names(R0), records:get(x, R0), records:get(y, R0), records:get(x, R1)}.

%% ── 9. Unmodified `seq_trace` ────────────────────────────────────────────────
g_seq_trace() ->
    seq_trace:set_token([]),
    _ = seq_trace:set_token(label, 77),
    _ = seq_trace:set_token(send, true),
    L = seq_trace:get_token(label),
    S = seq_trace:get_token(send),
    seq_trace:set_token([]),
    After = seq_trace:get_token(),
    {L, S, After}.

%% ── 10. Unmodified `trace` ───────────────────────────────────────────────────
g_trace() ->
    Sess = trace:session_create(g_test_sess, self(), []),
    I0 = trace:info(Sess, self(), flags),
    1 = trace:process(Sess, self(), true, [send]),
    I1 = trace:info(Sess, self(), flags),
    Ref = trace:delivered(Sess, self()),
    Got = receive {trace_delivered, _, Ref} -> ok after 100 -> timeout end,
    Destroyed = trace:session_destroy(Sess),
    {I0, I1, Got, Destroyed}.

%% ── 11. Unmodified `io_ansi` ─────────────────────────────────────────────────
g_io_ansi() ->
    {io_ansi:red(), io_ansi:green(), io_ansi:color(196),
     io_ansi:color(255, 0, 128), io_ansi:color_name_to_index(red),
     io_ansi:default_color()}.

%% ── 12-13. `prim_tty` & `prim_tty_sighandler` ────────────────────────────────
g_prim_tty() ->
    {prim_tty:npwcwidth($a), prim_tty:npwcwidth(16#4E2D), prim_tty:sizeof_wchar()}.

g_prim_tty_sighandler() ->
    St = #{parent => self(), reader => self()},
    {ok, St} = prim_tty_sighandler:handle_event(other, St),
    ok.

%% ── 14. Host-backed `net` (/etc/hostname + /sys/class/net via getdents64) ────
g_net() ->
    {ok, Host} = net:gethostname(),
    {ok, Ifs} = net:if_names(),
    {ok, LoIdx} = net:if_name2index("lo"),
    {ok, LoName} = net:if_index2name(LoIdx),
    {ok, Addrs} = net:getaddrinfo("127.0.0.1"),
    {is_list(Host) andalso length(Host) > 0, lists:keymember("lo", 2, Ifs),
     LoIdx, LoName, length(Addrs) >= 1}.

%% ── 15. Unmodified `socket` loopback TCP ─────────────────────────────────────
g_socket() ->
    Sup6 = socket:is_supported(ipv6),
    {ok, SL} = socket:open(inet, stream, tcp),
    ok = socket:bind(SL, #{family => inet, addr => {127, 0, 0, 1}, port => 0}),
    {ok, #{port := Port}} = socket:sockname(SL),
    ok = socket:listen(SL),
    {ok, SC} = socket:open(inet, stream, tcp),
    ok = socket:connect(SC, #{family => inet, addr => {127, 0, 0, 1}, port => Port}),
    {ok, SA} = socket:accept(SL),
    ok = socket:send(SC, <<"sock-ok">>),
    {ok, Data} = socket:recv(SA, 7),
    ok = socket:close(SC),
    ok = socket:close(SA),
    ok = socket:close(SL),
    {Sup6, Port > 0, Data}.

%% ── 16-21. Unmodified `inet_tcp`, `inet_udp`, `inet6_*`, `local_*` ───────────
g_inet_tcp() ->
    {ok, L} = inet_tcp:listen(0, [binary, {active, false}]),
    {ok, P} = inet:port(L),
    {ok, C} = inet_tcp:connect({127, 0, 0, 1}, P, [binary, {active, false}]),
    {ok, A} = inet_tcp:accept(L),
    ok = inet_tcp:send(C, <<"itcp">>),
    {ok, D} = inet_tcp:recv(A, 4),
    ok = inet_tcp:close(C), ok = inet_tcp:close(A), ok = inet_tcp:close(L),
    D.

g_inet_udp() ->
    {ok, U1} = inet_udp:open(0, [binary, {active, false}]),
    {ok, U2} = inet_udp:open(0, [binary, {active, false}]),
    {ok, P2} = inet:port(U2),
    ok = inet_udp:send(U1, {127, 0, 0, 1}, P2, <<"iudp">>),
    {ok, {{127, 0, 0, 1}, _, D}} = inet_udp:recv(U2, 0),
    ok = inet_udp:close(U1), ok = inet_udp:close(U2),
    D.

g_inet6_tcp() ->
    {inet6_tcp:family(), inet6_tcp:translate_ip(loopback)}.

g_inet6_udp() ->
    {inet6_udp:translate_ip(loopback), inet6_udp:getserv(80)}.

g_local_tcp() ->
    {local_tcp:translate_ip({local, <<"/tmp/a">>}), local_tcp:getserv(0)}.

g_local_udp() ->
    {local_udp:translate_ip({local, <<"/tmp/b">>}), local_udp:getserv(0)}.

%% ── 22-24. Unmodified `inet_db`, `inet_hosts`, `inet_config` ─────────────────
ensure_inet_db() ->
    case whereis(inet_db) of
        undefined -> {ok, _} = inet_db:start_link(), ok;
        _ -> ok
    end.

g_inet_db() ->
    ok = ensure_inet_db(),
    ok = inet_db:add_host({127, 0, 0, 42}, ["rattle.test"]),
    Eq = inet_db:eq_domains("Rattle.Test", "rattle.test"),
    Low = inet_db:tolower("AbC"),
    ok = inet_db:del_host({127, 0, 0, 42}),
    {Eq, Low}.

g_inet_hosts() ->
    ok = ensure_inet_db(),
    ok = inet_db:add_host({127, 0, 0, 43}, ["hosts.test"]),
    Res = inet_hosts:gethostbyname("hosts.test"),
    ok = inet_db:del_host({127, 0, 0, 43}),
    case Res of
        {ok, {hostent, _, _, inet, 4, [{127, 0, 0, 43}]}} -> ok;
        Other -> Other
    end.

g_inet_config() ->
    ok = ensure_inet_db(),
    inet_config:do_load_resolv({unix, linux}, fun(_) -> {error, enoent} end),
    is_list(inet_db:gethostname()).

%% ── 25. Live DETS (`dets` + `dets_v9`) on host filesystem ────────────────────
g_dets_live() ->
    case whereis(dets_sup) of
        undefined -> {ok, _} = dets_sup:start_link();
        _ -> ok
    end,
    case whereis(dets) of
        undefined -> {ok, _} = dets_server:start_link();
        _ -> ok
    end,
    Path = "/tmp/otp_rattle_g_dets.dets",
    _ = file:delete(Path),
    {ok, T} = dets:open_file(g_dets_tab, [{file, Path}, {type, set}]),
    ok = dets:insert(T, [{a, 10}, {b, 20}]),
    R1 = dets:lookup(T, a),
    R2 = dets:lookup(T, b),
    ok = dets:close(T),
    {ok, FI} = file:read_file_info(Path),
    Sz = element(2, FI),
    ok = file:delete(Path),
    {R1, R2, Sz > 0}.

%% ── 26-27. Live `disk_log` + `disk_log_1` + `wrap_log_reader` ────────────────
g_disk_log_live() ->
    case whereis(disk_log_sup) of
        undefined -> {ok, _} = disk_log_sup:start_link();
        _ -> ok
    end,
    case whereis(disk_log_server) of
        undefined -> {ok, _} = disk_log_server:start_link();
        _ -> ok
    end,
    Path = "/tmp/otp_rattle_g_dlog.log",
    _ = file:delete(Path),
    {ok, L} = disk_log:open([{name, g_dlog}, {file, Path}]),
    ok = disk_log:log(L, {msg, 1}),
    ok = disk_log:log(L, {msg, 2}),
    {Cont, Terms} = disk_log:chunk(L, start),
    eof = disk_log:chunk(L, Cont),
    ok = disk_log:close(L),
    ok = file:delete(Path),
    Terms.

g_wrap_log_reader() ->
    case whereis(disk_log_sup) of
        undefined -> {ok, _} = disk_log_sup:start_link();
        _ -> ok
    end,
    case whereis(disk_log_server) of
        undefined -> {ok, _} = disk_log_server:start_link();
        _ -> ok
    end,
    Base = "/tmp/otp_rattle_g_wrap",
    _ = file:delete(Base ++ ".1"),
    _ = file:delete(Base ++ ".idx"),
    _ = file:delete(Base ++ ".siz"),
    {ok, L} = disk_log:open([{name, g_wlog}, {file, Base}, {type, wrap}, {size, {4096, 2}}]),
    ok = disk_log:log(L, {wrap, 1}),
    ok = disk_log:log(L, {wrap, 2}),
    ok = disk_log:close(L),
    {ok, Cont0} = wrap_log_reader:open(Base),
    {Cont1, Terms} = wrap_log_reader:chunk(Cont0),
    ok = wrap_log_reader:close(Cont1),
    _ = file:delete(Base ++ ".1"),
    _ = file:delete(Base ++ ".idx"),
    _ = file:delete(Base ++ ".siz"),
    Terms.

%% ── 28-32. `logger_backend`, `logger_simple_h`, `logger_std_h`, `logger_h_common`, `error_logger`
g_logger_backend() ->
    logger_backend:log_allowed(#{level => info, msg => {string, "hi"}, meta => #{}}, logger,
                               #{handlers => [], filters => [], filter_default => log}).

g_logger_simple_h() ->
    {ok, Cfg} = logger_simple_h:adding_handler(#{id => simple, config => #{}}),
    maps:get(id, Cfg).

g_logger_std_h() ->
    Cfg = logger_std_h:filter_config(#{id => h, config => #{type => standard_io}}),
    maps:get(id, Cfg).

g_logger_h_common() ->
    Cfg = logger_h_common:filter_config(#{id => hc, config => #{olp => fake}}),
    maps:is_key(olp, maps:get(config, Cfg)).

g_error_logger() ->
    W = error_logger:warning_map(),
    lists:member(W, [warning, error, info]).

%% ── 33-35. `application_controller`, `kernel_config`, `kernel` ───────────────
g_application_controller() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    Apps = application_controller:which_applications(),
    is_list(Apps).

g_kernel_config() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    {ok, _} = kernel_config:init([]),
    ok.

g_kernel() ->
    {ok, {SupFlags, _Children}} = kernel:init([]),
    is_map(SupFlags).

%% ── 36-46. Distribution & Driver functional probes ───────────────────────────
g_net_adm() ->
    ok = ensure_inet_db(),
    H = net_adm:localhost(),
    is_list(H) andalso length(H) > 0.

g_global() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    case whereis(global_name_server) of
        undefined -> {ok, _} = global:start_link();
        _ -> ok
    end,
    yes = global:register_name(g_global_key, self()),
    Same = global:whereis_name(g_global_key) =:= self(),
    global:unregister_name(g_global_key),
    After = global:whereis_name(g_global_key),
    {Same, After}.

g_global_group() ->
    case whereis(application_controller) of
        undefined ->
            KernelApp = {application, kernel,
                         [{description, "ERTS"}, {vsn, "11.0.5"}, {modules, []},
                          {registered, []}, {applications, []}]},
            {ok, _} = application_controller:start(KernelApp);
        _ -> ok
    end,
    case whereis(global_name_server) of
        undefined -> {ok, _} = global:start_link();
        _ -> ok
    end,
    case whereis(global_group) of
        undefined -> {ok, _} = global_group:start_link();
        _ -> ok
    end,
    Names = global_group:registered_names({node, node()}),
    is_list(Names).

g_erl_distribution() ->
    {ok, {SupFlags, _}} = erl_distribution:init([]),
    is_map(SupFlags).

g_inet_epmd_dist() ->
    {inet_epmd_dist:nodelay(), inet_epmd_dist:check_ip(inet_tcp, {127, 0, 0, 1})}.

g_inet_epmd_socket() ->
    inet_epmd_socket:supported().

g_data_publisher() ->
    Cbs = data_publisher:behaviour_info(callbacks),
    is_list(Cbs) andalso length(Cbs) > 0.

g_dist_ac() ->
    {ok, _} = dist_ac:init([]),
    ok.

g_erl_reply() ->
    {ok, LS} = gen_tcp:listen(0, [binary, {active, false}]),
    {ok, Port} = inet:port(LS),
    PortAtom = list_to_atom(integer_to_list(Port)),
    _Pid = spawn(fun() -> erl_reply:reply(['127.0.0.1', PortAtom, 'hello_reply']) end),
    receive after 5 -> ok end,
    {ok, AS} = gen_tcp:accept(LS),
    {ok, Data} = gen_tcp:recv(AS, 0),
    ok = gen_tcp:close(AS),
    ok = gen_tcp:close(LS),
    Data.

g_gen_tcp_socket() ->
    gen_tcp_socket:callback_mode().

g_gen_udp_socket() ->
    gen_udp_socket:callback_mode().

%% ── Two-Node In-VM Loopback Distribution (Rattle VM virtual peer nodes) ──────
g_two_node_dist_rattle() ->
    {ok, _} = net_kernel:start('node_a@localhost', #{name_domain => shortnames}),
    Self = self(),
    Peer = spawn(fun() ->
        receive
            {ping, From, Payload} -> From ! {pong, Payload, node()}
        end
    end),
    ok = otp_rattle_dist:register_peer('node_b@localhost', peer_srv, Peer),
    true = net_kernel:connect_node('node_b@localhost'),
    Connected = lists:member('node_b@localhost', nodes()),
    {peer_srv, 'node_b@localhost'} ! {ping, Self, #{msg => <<"etf-wire-ok">>, nums => [1, 2, 3]}},
    Reply = receive {pong, P, _} -> P after 100 -> timeout end,
    ok = net_kernel:stop(),
    {Connected, Reply}.
