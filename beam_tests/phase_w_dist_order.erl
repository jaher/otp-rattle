-module(phase_w_dist_order).
-export([server/0, client/0]).

wait_ping(_Node, 0) -> pang;
wait_ping(Node, N) ->
    case net_adm:ping(Node) of
        pong -> pong;
        pang ->
            timer:sleep(50),
            wait_ping(Node, N - 1)
    end.

payload(I) ->
    case I rem 7 of
        0 -> (1 bsl 80) + I * 123456789;
        1 -> -((1 bsl 70) + I);
        2 -> #{k => I, bin => <<I:16/big>>, tag => ok};
        3 -> <<I:13/big>>;
        4 -> [I, I + 1 | tail_atom];
        5 -> {nested, {I, <<"utf8_β_🚀"/utf8>>}, I * 1.25};
        6 -> {neg_zero, -0.0, pos_zero, 0.0, I}
    end.

server() ->
    register(order_sink, self()),
    receive
        {handshake, From} ->
            From ! {sink_pid, self()},
            server_loop(1, 250, true, 0)
    after 20000 ->
        exit(handshake_timeout)
    end.

server_loop(Expected, Max, FifoOk, Checksum) when Expected > Max ->
    receive
        {rpc, Ref, From, Tag} ->
            From ! {rpc_reply, Ref, {Tag, Expected - 1}},
            server_loop(Expected, Max, FifoOk, Checksum);
        {finish, From} ->
            From ! {summary, FifoOk, Max, Checksum},
            exit({done, Max})
    after 10000 ->
        exit(finish_timeout)
    end;
server_loop(Expected, Max, FifoOk, Checksum) ->
    receive
        {msg, Seq, Pay} ->
            OrderMatch = (Seq =:= Expected),
            PayMatch = (Pay =:= payload(Seq)),
            NewOk = FifoOk andalso OrderMatch andalso PayMatch,
            server_loop(Expected + 1, Max, NewOk, Checksum + Seq);
        {rpc, Ref, From, Tag} ->
            From ! {rpc_reply, Ref, {Tag, Expected - 1}},
            server_loop(Expected, Max, FifoOk, Checksum)
    after 15000 ->
        exit({server_timeout, Expected})
    end.

handshake_sink(_Srv, 0) ->
    error(sink_handshake_timeout);
handshake_sink(Srv, N) ->
    {order_sink, Srv} ! {handshake, self()},
    receive
        {sink_pid, P} -> P
    after 150 ->
        handshake_sink(Srv, N - 1)
    end.

client() ->
    Srv = 'wsrv@127.0.0.1',
    pong = wait_ping(Srv, 200),
    SinkPid = handshake_sink(Srv, 80),
    MRef = monitor(process, SinkPid),
    %% Blast 250 ordered mixed-type ETF messages with 10 interleaved synchronous RPCs
    RpcReplies = send_and_interleave(1, 250, SinkPid, []),
    SinkPid ! {finish, self()},
    Summary = receive
        {summary, FifoOk, Count, Csum} -> {FifoOk, Count, Csum}
    after 15000 ->
        error(summary_timeout)
    end,
    DownReason = receive
        {'DOWN', MRef, process, SinkPid, Reason} -> Reason
    after 15000 ->
        error(down_timeout)
    end,
    {node(SinkPid), Summary, lists:reverse(RpcReplies), DownReason}.

send_and_interleave(I, Max, _Sink, Acc) when I > Max ->
    Acc;
send_and_interleave(I, Max, Sink, Acc) ->
    Sink ! {msg, I, payload(I)},
    Acc1 = case I rem 25 of
        0 ->
            Ref = make_ref(),
            Sink ! {rpc, Ref, self(), I},
            receive
                {rpc_reply, Ref, Reply} -> [Reply | Acc]
            after 10000 ->
                error({rpc_timeout, I})
            end;
        _ ->
            Acc
    end,
    send_and_interleave(I + 1, Max, Sink, Acc1).
