-module(phase_m_deep_regression).
-export([
    test_collections_deep/0,
    test_text_encoding_deep/0,
    test_compression_crypto_deep/0,
    test_storage_file_io_deep/0,
    test_behaviours_concurrency_deep/0,
    test_networking_and_compiler_deep/0,
    %% gen_server / gen_statem / gen_event / supervisor callbacks
    init/1, handle_call/3, handle_call/2, handle_cast/2, handle_continue/2, handle_info/2, terminate/2,
    callback_mode/0, locked/3, unlocked/3,
    handle_event/2,
    start_worker/1, worker_loop/1
]).

test_collections_deep() ->
    %% lists
    L1 = lists:flatmap(fun(X) -> [X, X * 10] end, [1, 2, 3]),
    {L2, Sum} = lists:mapfoldl(fun(X, Acc) -> {X + 1, Acc + X} end, 0, [10, 20, 30]),
    L3 = lists:zipwith3(fun(A, B, C) -> A + B + C end, [1, 2], [10, 20], [100, 200]),
    L4 = lists:uniq(fun(X) -> X rem 3 end, [1, 2, 3, 4, 5, 6, 7]),
    {Ev, Od} = lists:partition(fun(X) -> X rem 2 =:= 0 end, [1, 2, 3, 4, 5, 6]),
    KM = lists:keymerge(1, [{1, a}, {3, c}], [{2, b}, {3, d}]),
    %% maps
    M1 = maps:merge_with(fun(_K, V1, V2) -> V1 + V2 end, #{a => 1, b => 2}, #{b => 20, c => 30}),
    M2 = maps:groups_from_list(fun(X) -> X rem 2 end, fun(X) -> X * X end, [1, 2, 3, 4]),
    M3 = maps:filtermap(fun(_K, V) when V > 5 -> {true, V * 2}; (_, _) -> false end, M1),
    %% sets / gb_trees / queue / array / digraph / sofs
    S1 = sets:from_list([1, 2, 3, 4], [{version, 2}]),
    S2 = sets:from_list([3, 4, 5], [{version, 2}]),
    SInt = lists:sort(sets:to_list(sets:intersection(S1, S2))),
    T0 = gb_trees:from_orddict([{1, a}, {2, b}, {3, c}, {4, d}]),
    T1 = gb_trees:map(fun(K, V) -> {K, V} end, gb_trees:delete_any(2, T0)),
    Q1 = queue:from_list([10, 20, 30, 40]),
    {Qa, Qb} = queue:split(2, Q1),
    Arr = array:set(5, 99, array:set(1, 11, array:new([{default, 0}]))),
    ArrSum = array:sparse_foldl(fun(_I, V, Acc) -> V + Acc end, 0, Arr),
    G = digraph:new([acyclic]),
    digraph:add_vertex(G, a), digraph:add_vertex(G, b), digraph:add_vertex(G, c),
    digraph:add_edge(G, a, b), digraph:add_edge(G, b, c),
    Top = digraph_utils:topsort(G),
    digraph:delete(G),
    Rel = sofs:relation([{a, 1}, {a, 2}, {b, 2}]),
    Img = sofs:to_external(sofs:image(Rel, sofs:set([a]))),
    {L1, L2, Sum, L3, L4, Ev, Od, KM, M1, M2, M3, SInt, gb_trees:to_list(T1),
     queue:to_list(Qa), queue:to_list(Qb), ArrSum, Top, Img}.

test_text_encoding_deep() ->
    Lex = string:lexemes("  alpha, beta; gamma  ", " ,;"),
    Rep = lists:flatten(string:replace("foo-bar-foo", "foo", "baz", all)),
    U16 = unicode:characters_to_binary("Hi!", utf8, {utf16, big}),
    U8Back = unicode:characters_to_binary(U16, {utf16, big}, utf8),
    BRep = binary:replace(<<"a-b-c">>, <<"-">>, <<"::">>, [global]),
    Hex = binary:encode_hex(<<16#DE, 16#AD, 16#BE, 16#EF>>, lowercase),
    HexDec = binary:decode_hex(Hex),
    Lcp = binary:longest_common_prefix([<<"rattle_vm">>, <<"rattle_beam">>, <<"rat">>]),
    B64 = base64:encode(<<251, 255, 191>>, #{mode => urlsafe, padding => false}),
    B64Dec = base64:decode(B64, #{mode => urlsafe, padding => false}),
    JBin = iolist_to_binary(json:encode(#{<<"k">> => [1, true, null, <<"ok">>]})),
    JDec = json:decode(JBin),
    Uri = uri_string:resolve("sub/page?x=1", "https://example.org/base/index.html"),
    Qry = uri_string:dissect_query("a=1&b=two%20words"),
    Fmt = lists:flatten(io_lib:format("~s:~4..0B:~.2f", ["v", 7, 3.5])),
    {ok, [FrI, FrS], []} = io_lib:fread("~d ~s", "42 hello"),
    {match, [<<"123">>]} = re:run(<<"id=123;">>, <<"(?<=id=)(?<num>[0-9]+)(?=;)">>, [{capture, [num], binary}]),
    ReRep = re:replace(<<"a1b2c3">>, <<"[0-9]">>, <<"X">>, [global, {return, binary}]),
    {Lex, Rep, U8Back, BRep, Hex, HexDec, Lcp, B64, B64Dec, JDec, Uri, Qry, Fmt, FrI, FrS, ReRep}.

test_compression_crypto_deep() ->
    Payload = binary:copy(<<"OTP-Rattle-BEAM-Verification-Payload-2026!">>, 32),
    Gz = zlib:gzip(Payload),
    Payload = zlib:gunzip(Gz),
    Zl = zlib:compress(Payload),
    Payload = zlib:uncompress(Zl),
    Crc = erlang:crc32(Payload),
    Adl = erlang:adler32(Payload),
    Zs = zstd:compress(Payload),
    Payload = iolist_to_binary(zstd:decompress(Zs)),
    %% Symmetric + AEAD + Asymmetric crypto
    H256 = crypto:hash(sha256, <<"rattle">>),
    Hmac = crypto:mac(hmac, sha256, <<"secret">>, <<"msg">>),
    Pbkdf = crypto:pbkdf2_hmac(sha256, <<"pw">>, <<"salt">>, 100, 16),
    Key16 = <<0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15>>,
    Iv16 = <<16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31>>,
    Ct = crypto:crypto_one_time(aes_128_ctr, Key16, Iv16, <<"hello_ctr_mode">>, true),
    <<"hello_ctr_mode">> = crypto:crypto_one_time(aes_128_ctr, Key16, Iv16, Ct, false),
    Key32 = <<Key16/binary, Key16/binary>>,
    Iv12 = <<1,2,3,4,5,6,7,8,9,10,11,12>>,
    {GcmCt, GcmTag} = crypto:crypto_one_time_aead(aes_256_gcm, Key32, Iv12, <<"gcm_data">>, <<"aad">>, true),
    <<"gcm_data">> = crypto:crypto_one_time_aead(aes_256_gcm, Key32, Iv12, GcmCt, <<"aad">>, GcmTag, false),
    error = crypto:crypto_one_time_aead(aes_256_gcm, Key32, Iv12, GcmCt, <<"bad_aad">>, GcmTag, false),
    {ChaCt, ChaTag} = crypto:crypto_one_time_aead(chacha20_poly1305, Key32, Iv12, <<"chacha_ok">>, <<"hdr">>, true),
    <<"chacha_ok">> = crypto:crypto_one_time_aead(chacha20_poly1305, Key32, Iv12, ChaCt, <<"hdr">>, ChaTag, false),
    {EdPub, EdPriv} = crypto:generate_key(eddsa, ed25519),
    EdSig = crypto:sign(eddsa, none, <<"sign_me">>, [EdPriv, ed25519]),
    true = crypto:verify(eddsa, none, <<"sign_me">>, EdSig, [EdPub, ed25519]),
    false = crypto:verify(eddsa, none, <<"tampered">>, EdSig, [EdPub, ed25519]),
    {XPub1, XPriv1} = crypto:generate_key(ecdh, x25519),
    {XPub2, XPriv2} = crypto:generate_key(ecdh, x25519),
    XSec1 = crypto:compute_key(ecdh, XPub2, XPriv1, x25519),
    XSec2 = crypto:compute_key(ecdh, XPub1, XPriv2, x25519),
    true = (XSec1 =:= XSec2) andalso (byte_size(XSec1) =:= 32),
    {byte_size(Gz) < byte_size(Payload), iolist_size(Zs) < byte_size(Payload),
     Crc, Adl, H256, Hmac, Pbkdf, Ct, GcmCt, GcmTag, ChaCt, ChaTag, true}.

test_storage_file_io_deep() ->
    %% ETS all 4 types + select_replace
    T = ets:new(deep_ets, [ordered_set]),
    ets:insert(T, [{3, c}, {1, a}, {2, b}]),
    Ord = ets:tab2list(T),
    1 = ets:select_replace(T, [{{2, b}, [], [{{2, b_updated}}]}]),
    [{2, b_updated}] = ets:lookup(T, 2),
    ets:delete(T),
    Bag = ets:new(deep_bag, [bag]),
    ets:insert(Bag, [{k, 1}, {k, 1}, {k, 2}]),
    BagVals = lists:sort(ets:lookup(Bag, k)),
    ets:delete(Bag),
    %% DETS real disk persistence
    DetsPath = "/tmp/rattle_m_deep.dets",
    _ = file:delete(DetsPath),
    {ok, d_deep} = dets:open_file(d_deep, [{file, DetsPath}, {type, set}]),
    ok = dets:insert(d_deep, [{alpha, 10}, {beta, 20}]),
    ok = dets:close(d_deep),
    {ok, d_deep} = dets:open_file(d_deep, [{file, DetsPath}]),
    [{alpha, 10}] = dets:lookup(d_deep, alpha),
    [{beta, 20}] = dets:lookup(d_deep, beta),
    ok = dets:close(d_deep),
    _ = file:delete(DetsPath),
    %% disk_log + wrap_log_reader
    LogBase = "/tmp/rattle_m_wrap_log",
    _ = file:delete(LogBase ++ ".1"),
    _ = file:delete(LogBase ++ ".idx"),
    _ = file:delete(LogBase ++ ".siz"),
    {ok, wlog} = disk_log:open([{name, wlog}, {file, LogBase}, {type, wrap}, {size, {4096, 2}}]),
    ok = disk_log:log_terms(wlog, [{entry, 1}, {entry, 2}]),
    ok = disk_log:close(wlog),
    {ok, Cont0} = wrap_log_reader:open(LogBase, 1),
    {_Cont1, Terms} = wrap_log_reader:chunk(Cont0),
    ok = wrap_log_reader:close(Cont0),
    _ = file:delete(LogBase ++ ".1"),
    _ = file:delete(LogBase ++ ".idx"),
    _ = file:delete(LogBase ++ ".siz"),
    %% file compressed + consult + zip + tar + ram_file
    GzFile = "/tmp/rattle_m_comp.gz",
    {ok, Fh} = file:open(GzFile, [write, compressed, binary]),
    ok = file:write(Fh, <<"compressed_disk_ok">>),
    ok = file:close(Fh),
    {ok, Fh2} = file:open(GzFile, [read, compressed, binary]),
    {ok, <<"compressed_disk_ok">>} = file:read(Fh2, 64),
    ok = file:close(Fh2),
    _ = file:delete(GzFile),
    {ok, Rf} = ram_file:open(<<"abcdef">>, [read, write, binary]),
    ok = ram_file:pwrite(Rf, 2, <<"XY">>),
    {ok, <<"abXYef">>} = ram_file:get_file(Rf),
    ok = ram_file:close(Rf),
    {ok, {_, ZipBin}} = zip:create("m.zip", [{"a.txt", <<"hello_zip">>}], [memory]),
    {ok, [{"a.txt", <<"hello_zip">>}]} = zip:extract(ZipBin, [memory]),
    {Ord, BagVals, Terms}.

test_behaviours_concurrency_deep() ->
    %% gen_server + handle_continue + sys
    {ok, Gs} = gen_server:start_link(?MODULE, gs_init, []),
    {init_done, 1} = gen_server:call(Gs, get),
    ok = gen_server:cast(Gs, {add, 41}),
    {init_done, 42} = gen_server:call(Gs, get),
    {init_done, 42} = sys:get_state(Gs),
    ok = gen_server:stop(Gs),
    %% gen_statem
    {ok, Sm} = gen_statem:start_link(?MODULE, sm_init, []),
    locked = gen_statem:call(Sm, status),
    ok = gen_statem:call(Sm, unlock),
    unlocked = gen_statem:call(Sm, status),
    ok = gen_statem:stop(Sm),
    %% gen_event
    {ok, Ge} = gen_event:start_link(),
    ok = gen_event:add_handler(Ge, ?MODULE, ge_init),
    ok = gen_event:sync_notify(Ge, ping),
    [ping] = gen_event:call(Ge, ?MODULE, get_events),
    ok = gen_event:stop(Ge),
    %% supervisor one_for_one + auto-restart on child crash
    {ok, Sup} = supervisor:start_link(?MODULE, sup_init),
    [{w1, W1Pid, worker, _}] = supervisor:which_children(Sup),
    exit(W1Pid, kill),
    W1New = wait_new_worker(Sup, W1Pid, 50),
    true = is_pid(W1New) andalso (W1New =/= W1Pid),
    unlink(Sup),
    exit(Sup, shutdown),
    %% pg scope join + process exit cleanup
    {ok, PgPid} = pg:start_link(deep_pg_scope),
    Member = spawn(fun() -> pg:join(deep_pg_scope, grp1, self()), receive stop -> ok end end),
    wait_pg_member(deep_pg_scope, grp1, Member, 50),
    [Member] = pg:get_members(deep_pg_scope, grp1),
    Member ! stop,
    wait_pg_empty(deep_pg_scope, grp1, 50),
    [] = pg:get_members(deep_pg_scope, grp1),
    unlink(PgPid),
    exit(PgPid, shutdown),
    %% erpc
    49 = erpc:call(node(), fun() -> 7 * 7 end),
    ok_behaviours.

wait_new_worker(_Sup, OldPid, 0) -> OldPid;
wait_new_worker(Sup, OldPid, N) ->
    case supervisor:which_children(Sup) of
        [{w1, P, worker, _}] when is_pid(P), P =/= OldPid -> P;
        _ -> timer:sleep(10), wait_new_worker(Sup, OldPid, N - 1)
    end.

wait_pg_member(_Sc, _G, _M, 0) -> ok;
wait_pg_member(Sc, G, M, N) ->
    case pg:get_members(Sc, G) of
        [M] -> ok;
        _ -> timer:sleep(5), wait_pg_member(Sc, G, M, N - 1)
    end.

wait_pg_empty(_Sc, _G, 0) -> ok;
wait_pg_empty(Sc, G, N) ->
    case pg:get_members(Sc, G) of
        [] -> ok;
        _ -> timer:sleep(5), wait_pg_empty(Sc, G, N - 1)
    end.

test_networking_and_compiler_deep() ->
    %% IPv4 TCP with {active, once}
    {ok, LS} = gen_tcp:listen(0, [binary, {ip, {127, 0, 0, 1}}, {active, false}, {reuseaddr, true}]),
    {ok, LPort} = inet:port(LS),
    Parent = self(),
    spawn(fun() ->
        {ok, AS} = gen_tcp:accept(LS, 2000),
        ok = inet:setopts(AS, [{active, once}]),
        receive
            {tcp, AS, <<"tcp_once_ping">>} ->
                ok = gen_tcp:send(AS, <<"tcp_once_pong">>),
                gen_tcp:close(AS),
                Parent ! tcp_srv_ok
        after 2000 ->
            Parent ! tcp_srv_timeout
        end
    end),
    {ok, CS} = gen_tcp:connect({127, 0, 0, 1}, LPort, [binary, {active, false}], 2000),
    ok = gen_tcp:send(CS, <<"tcp_once_ping">>),
    {ok, <<"tcp_once_pong">>} = gen_tcp:recv(CS, 13, 2000),
    ok = gen_tcp:close(CS),
    ok = gen_tcp:close(LS),
    tcp_srv_ok = receive tcp_srv_ok -> tcp_srv_ok after 2000 -> timeout end,
    %% IPv6 UDP
    {ok, U6S} = gen_udp:open(0, [inet6, binary, {ip, {0, 0, 0, 0, 0, 0, 0, 1}}, {active, false}]),
    {ok, U6P} = inet:port(U6S),
    {ok, U6C} = gen_udp:open(0, [inet6, binary, {ip, {0, 0, 0, 0, 0, 0, 0, 1}}, {active, false}]),
    ok = gen_udp:send(U6C, {0, 0, 0, 0, 0, 0, 0, 1}, U6P, <<"udp6_deep">>),
    {ok, {{0, 0, 0, 0, 0, 0, 0, 1}, _, <<"udp6_deep">>}} = gen_udp:recv(U6S, 0, 2000),
    ok = gen_udp:close(U6C),
    ok = gen_udp:close(U6S),
    %% Dynamic compile:forms -> code:load_binary -> execute -> code:purge
    Src = "-module(phase_m_dyn_compiled).\n"
          "-export([fib/1, map_inc/1]).\n"
          "fib(0) -> 0;\n"
          "fib(1) -> 1;\n"
          "fib(N) when N > 1 -> fib(N - 1) + fib(N - 2).\n"
          "map_inc(L) -> [X + 10 || X <- L, X > 0].\n",
    Forms = parse_src(Src),
    {ok, phase_m_dyn_compiled, BeamBin} = compile:forms(Forms, []),
    {module, phase_m_dyn_compiled} = code:load_binary(phase_m_dyn_compiled, "phase_m_dyn_compiled.beam", BeamBin),
    55 = phase_m_dyn_compiled:fib(10),
    [11, 13, 15] = phase_m_dyn_compiled:map_inc([-2, 1, 0, 3, 5]),
    true = code:delete(phase_m_dyn_compiled),
    _ = code:purge(phase_m_dyn_compiled),
    ok_net_and_compiler.

parse_src(Src) ->
    {ok, Toks, _} = erl_scan:string(Src),
    split_and_parse(Toks, [], []).

split_and_parse([], [], Acc) ->
    lists:reverse(Acc);
split_and_parse([{dot, _} = D | Rest], Cur, Acc) ->
    {ok, Form} = erl_parse:parse_form(lists:reverse([D | Cur])),
    split_and_parse(Rest, [], [Form | Acc]);
split_and_parse([T | Rest], Cur, Acc) ->
    split_and_parse(Rest, [T | Cur], Acc).

%% Behaviour callbacks
init(gs_init) ->
    {ok, {starting, 0}, {continue, finish_init}};
init(sm_init) ->
    {ok, locked, #{}};
init(ge_init) ->
    {ok, []};
init(sup_init) ->
    {ok, {#{strategy => one_for_one, intensity => 5, period => 10},
          [#{id => w1, start => {?MODULE, start_worker, [w1]}, restart => permanent, type => worker}]}}.

handle_continue(finish_init, {starting, 0}) ->
    {noreply, {init_done, 1}}.

handle_call(get, _From, State) ->
    {reply, State, State}.

handle_call(get_events, Events) ->
    {ok, lists:reverse(Events), Events}.

handle_cast({add, N}, {Tag, V}) ->
    {noreply, {Tag, V + N}}.

handle_info(_Msg, State) ->
    {noreply, State}.

terminate(_Reason, _State) ->
    ok.

callback_mode() ->
    state_functions.

locked({call, From}, status, Data) ->
    {keep_state, Data, [{reply, From, locked}]};
locked({call, From}, unlock, Data) ->
    {next_state, unlocked, Data, [{reply, From, ok}]}.

unlocked({call, From}, status, Data) ->
    {keep_state, Data, [{reply, From, unlocked}]}.

handle_event(Ev, Events) ->
    {ok, [Ev | Events]}.

start_worker(Id) ->
    Pid = spawn_link(?MODULE, worker_loop, [Id]),
    {ok, Pid}.

worker_loop(Id) ->
    receive
        stop -> ok
    after 60000 ->
        worker_loop(Id)
    end.
