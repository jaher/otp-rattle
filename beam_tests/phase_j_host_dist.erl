-module(phase_j_host_dist).

-export([
    j_host_fs_syscalls/0,
    j_host_clock_entropy_pid/0,
    j_host_tcp_udp_real/0,
    j_hibernate_wakeup/0,
    j_hibernate0_wakeup/0,
    hibernate_resume/2,
    dist_server/0,
    dist_client/0
]).

%% ── 1. Real Host Linux Filesystem Syscalls (mkdir/rmdir/chdir/getcwd/chmod/symlink/readlink)
j_host_fs_syscalls() ->
    Base = "/tmp/otp_rattle_host_fs_" ++ os:getpid(),
    Sub = Base ++ "/sub",
    File = Sub ++ "/hello.txt",
    Link = Base ++ "/hello_link",
    _ = file:delete(Link),
    _ = file:delete(File),
    _ = file:del_dir(Sub),
    _ = file:del_dir(Base),
    ok = file:make_dir(Base),
    ok = file:make_dir(Sub),
    ok = file:write_file(File, <<"host-syscall-ok">>),
    ok = file:change_mode(File, 8#644),
    ok = file:make_symlink(File, Link),
    {ok, Target} = file:read_link(Link),
    {ok, Data} = file:read_file(Link),
    {ok, OrigCwd} = file:get_cwd(),
    ok = file:set_cwd(Sub),
    {ok, NewCwd} = file:get_cwd(),
    ok = file:set_cwd(OrigCwd),
    ok = file:delete(Link),
    ok = file:delete(File),
    ok = file:del_dir(Sub),
    ok = file:del_dir(Base),
    CwdOk = (NewCwd =:= Sub),
    TargetOk = (Target =:= File),
    {TargetOk, Data, CwdOk}.

%% ── 2. Real Host Clock, Monotonic Time, CSPRNG (`getrandom`), and OS PID ──
j_host_clock_entropy_pid() ->
    PidStr = os:getpid(),
    PidInt = list_to_integer(PidStr),
    T1 = os:system_time(second),
    M1 = erlang:monotonic_time(nanosecond),
    R1 = crypto:strong_rand_bytes(32),
    R2 = crypto:strong_rand_bytes(32),
    {{Yr, Mo, Dy}, {Hr, Mi, Sc}} = erlang:universaltime(),
    M2 = erlang:monotonic_time(nanosecond),
    {
        PidInt > 0,
        T1 > 1700000000,
        byte_size(R1) =:= 32,
        byte_size(R2) =:= 32,
        R1 =/= R2,
        Yr >= 2026,
        Mo >= 1 andalso Mo =< 12,
        Dy >= 1 andalso Dy =< 31,
        Hr >= 0 andalso Hr =< 23,
        Mi >= 0 andalso Mi =< 59,
        Sc >= 0 andalso Sc =< 59,
        M2 >= M1
    }.

%% ── 3. Real Host BSD IPv4 TCP & UDP Loopback Sockets ──────────────────────
j_host_tcp_udp_real() ->
    %% TCP listen/connect/accept/send/recv/sockname/peername/close
    {ok, LSock} = gen_tcp:listen(0, [binary, {active, false}]),
    {ok, LPort} = inet:port(LSock),
    {ok, CSock} = gen_tcp:connect({127, 0, 0, 1}, LPort, [binary, {active, false}]),
    {ok, ASock} = gen_tcp:accept(LSock),
    {ok, {{127, 0, 0, 1}, CPort}} = inet:sockname(CSock),
    {ok, {{127, 0, 0, 1}, APeerPort}} = inet:peername(ASock),
    ok = gen_tcp:send(CSock, <<"hello-tcp-host">>),
    {ok, Got1} = gen_tcp:recv(ASock, 14),
    ok = gen_tcp:send(ASock, <<"reply-tcp-host">>),
    {ok, Got2} = gen_tcp:recv(CSock, 14),
    ok = gen_tcp:close(CSock),
    ok = gen_tcp:close(ASock),
    ok = gen_tcp:close(LSock),
    %% UDP open/send/recv/close
    {ok, U1} = gen_udp:open(0, [binary, {active, false}]),
    {ok, U2} = gen_udp:open(0, [binary, {active, false}]),
    {ok, UP2} = inet:port(U2),
    ok = gen_udp:send(U1, {127, 0, 0, 1}, UP2, <<"hello-udp-host">>),
    {ok, {{127, 0, 0, 1}, _UP1, UData}} = gen_udp:recv(U2, 0),
    ok = gen_udp:close(U1),
    ok = gen_udp:close(U2),
    {LPort > 0, CPort =:= APeerPort, Got1, Got2, UData}.

%% ── 3b. Regression probe for erlang:hibernate/3 (exposed by OTP 29 supervisor auto-hibernation in wa_raft)
j_hibernate_wakeup() ->
    Self = self(),
    P = spawn_link(fun() ->
        erlang:hibernate(?MODULE, hibernate_resume, [Self, 40])
    end),
    receive after 20 -> ok end,
    P ! {wake, 2},
    receive
        {resumed, Val} -> Val
    after 2000 ->
        timeout
    end.

hibernate_resume(Parent, Base) ->
    receive
        {wake, Delta} -> Parent ! {resumed, Base + Delta}
    end.

%% ── 3c. Regression probe for OTP 28/29 erlang:hibernate/0 (stack-preserving hibernation)
j_hibernate0_wakeup() ->
    Self = self(),
    P = spawn_link(fun() ->
        R = erlang:hibernate(),
        receive
            {wake, X} -> Self ! {R, X}
        end
    end),
    receive after 20 -> ok end,
    P ! {wake, 99},
    receive
        Res -> Res
    after 2000 ->
        timeout
    end.

%% ── 4. True Multi-VM TCP Distribution Peer Test (2 separate OS processes) ─
dist_server() ->
    register(echo_srv, self()),
    dist_server_loop().

dist_server_loop() ->
    receive
        {ping, From, Payload} ->
            From ! {pong, node(), self(), Payload},
            dist_server_loop();
        {'$gen_call', From, {add, A, B}} ->
            gen:reply(From, {sum, A + B, node()}),
            dist_server_loop();
        stop ->
            ok
    after 30000 ->
        timeout
    end.

dist_client() ->
    Peer = 'srv@127.0.0.1',
    ok = wait_ping(Peer, 100),
    Nodes = nodes(),
    %% 1. Direct {RegName, Node} ! Msg with transparent remote Pid reply
    {echo_srv, Peer} ! {ping, self(), <<"cross-vm-etf">>},
    {RemoteNode, RemotePid, GotPayload} = receive
        {pong, RN, RP, P} -> {RN, RP, P}
    after 5000 ->
        error(ping_timeout)
    end,
    PidNodeOk = (node(RemotePid) =:= Peer),
    %% 2. Direct send to transparent RemotePid!
    RemotePid ! {ping, self(), <<"direct-remote-pid">>},
    Got2 = receive
        {pong, _, _, P2} -> P2
    after 5000 ->
        error(pid_send_timeout)
    end,
    %% 3. Full OTP gen_server:call({Name, Node}, Req) (tests remote monitor + remote alias reply!)
    CallRes = gen_server:call({echo_srv, Peer}, {add, 19, 23}, 5000),
    %% 4. Remote monitor + graceful stop -> {'DOWN', MRef, process, _, normal}
    MRef = erlang:monitor(process, {echo_srv, Peer}),
    {echo_srv, Peer} ! stop,
    DownReason = receive
        {'DOWN', MRef, process, _, R} -> R
    after 5000 ->
        error(down_timeout)
    end,
    {
        lists:member(Peer, Nodes),
        RemoteNode =:= Peer,
        PidNodeOk,
        GotPayload,
        Got2,
        CallRes,
        DownReason
    }.

wait_ping(Peer, N) when N > 0 ->
    case net_adm:ping(Peer) of
        pong -> ok;
        pang ->
            receive after 50 -> ok end,
            wait_ping(Peer, N - 1)
    end;
wait_ping(Peer, 0) ->
    error({ping_failed, Peer}).
