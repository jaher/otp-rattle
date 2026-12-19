-module(phase_j_wave4a_native).
-export([
    test_inet_res/0,
    test_erts_debug/0,
    test_erl_debugger/0,
    test_code/0,
    test_code_server/0,
    test_wrap_log_reader/0,
    test_logger_config/0,
    test_logger_formatter/0,
    test_logger_simple_h/0,
    test_logger_sup/0
]).

test_inet_res() ->
    %% Spawn a real loopback UDP DNS responder on 127.0.0.1:0 using gen_udp + inet_dns
    {ok, Srv} = gen_udp:open(0, [binary, {active, false}, {ip, {127, 0, 0, 1}}]),
    {ok, Port} = inet:port(Srv),
    Self = self(),
    spawn(fun() ->
        Loop = fun F(0) -> ok; F(N) ->
            case gen_udp:recv(Srv, 0, 2500) of
                {ok, {Ip, P, ReqBin}} ->
                    {ok, ReqRec} = inet_dns:decode(ReqBin),
                    Hdr = inet_dns:msg(ReqRec, header),
                    Id = inet_dns:header(Hdr, id),
                    [Q | _] = inet_dns:msg(ReqRec, qdlist),
                    Domain = inet_dns:dns_query(Q, domain),
                    Type = inet_dns:dns_query(Q, type),
                    {Rcode, Ans} = case {Domain, Type} of
                        {"example.test", a} ->
                            {0, [inet_dns:make_rr([{domain, Domain}, {type, a}, {class, in}, {ttl, 60}, {data, {10, 20, 30, 40}}])]};
                        {"example.test", txt} ->
                            {0, [inet_dns:make_rr([{domain, Domain}, {type, txt}, {class, in}, {ttl, 60}, {data, ["hello-rattle-dns"]}])]};
                        {"missing.test", a} ->
                            {3, []};
                        _ ->
                            {0, []}
                    end,
                    RespHdr = inet_dns:make_header([{id, Id}, {qr, true}, {opcode, query}, {aa, true}, {rd, true}, {ra, true}, {rcode, Rcode}]),
                    RespMsg = inet_dns:make_msg([{header, RespHdr}, {qdlist, [Q]}, {anlist, Ans}]),
                    ok = gen_udp:send(Srv, Ip, P, inet_dns:encode(RespMsg)),
                    F(N - 1);
                _ -> ok
            end
        end,
        Loop(4),
        gen_udp:close(Srv),
        Self ! dns_srv_done
    end),
    Opts = [{nameservers, [{{127, 0, 0, 1}, Port}]}, {timeout, 2500}, {retry, 1}, {edns, false}],
    {ok, ResA} = inet_res:resolve("example.test", in, a, Opts),
    {msg, MsgPL} = inet_res:dns_msg(ResA),
    {rr, FirstRR} = hd(proplists:get_value(anlist, MsgPL)),
    LookA = inet_res:lookup("example.test", in, a, Opts),
    LookTxt = inet_res:lookup("example.test", in, txt, Opts),
    NxRes = inet_res:resolve("missing.test", in, a, Opts),
    receive dns_srv_done -> ok after 3000 -> ok end,
    {
        proplists:get_value(domain, FirstRR),
        proplists:get_value(type, FirstRR),
        proplists:get_value(data, FirstRR),
        LookA,
        LookTxt,
        NxRes,
        length(inet_res:module_info(exports))
    }.

test_erts_debug() ->
    S1 = erts_debug:same(alpha, alpha),
    S2 = erts_debug:same(alpha, beta),
    FS = erts_debug:flat_size({a, b, c}) > 0,
    SZ = erts_debug:size([1, 2, 3]) > 0,
    SS = is_integer(erts_debug:size_shared([1, 2, 3])),
    CS = erts_debug:copy_shared({hello, [1, 2, 3]}),
    Etf = term_to_binary({decoded, 42}),
    DE = erts_debug:dist_ext_to_term({}, Etf),
    UA = erts_debug:unaligned_bitstring(<<1, 2, 3, 4>>, 3),
    FlatErr = try erts_debug:map_info(#{a => 1}) catch error:badarg -> badarg end,
    BigMap = maps:from_list([{I, I} || I <- lists:seq(1, 40)]),
    MI = erts_debug:map_info(BigMap),
    HasLeafs = proplists:is_defined(leafs, MI),
    InstrsOk = is_list(erts_debug:instructions()) andalso length(erts_debug:instructions()) > 0,
    InterpOk = is_integer(erts_debug:interpreter_size()),
    {
        S1, S2, FS, SZ, SS, CS, DE, UA, FlatErr, HasLeafs,
        InstrsOk, InterpOk,
        length(erts_debug:module_info(exports))
    }.

test_erl_debugger() ->
    Sup = erl_debugger:supported(),
    W = try erl_debugger:whereis() catch error:undef -> undef end,
    I = try erl_debugger:instrumentations() catch error:undef -> undef end,
    {Sup, W, I, length(erl_debugger:module_info(exports))}.

test_code() ->
    Ext = code:objfile_extension(),
    Mode = code:get_mode(),
    CovSup = code:coverage_support(),
    CovMode0 = code:get_coverage_mode(),
    Path0 = code:get_path(),
    true = is_list(Path0),
    true = code:add_pathz("/tmp"),
    HasAdded = lists:member("/tmp", code:get_path()),
    true = code:del_path("/tmp"),
    HasAfterDel = lists:member("/tmp", code:get_path()),
    %% module_md5 & get_chunk & get_object_code & which on this test module
    WhichSelf = code:which(?MODULE),
    IsLoadedSelf = element(1, code:is_loaded(?MODULE)),
    {?MODULE, ObjBin, _} = code:get_object_code(?MODULE),
    Md5Self = code:module_md5(ObjBin),
    ExpChunk = code:get_chunk(ObjBin, "ExpT"),
    {ok, {?MODULE, BeamMd5}} = beam_lib:md5(WhichSelf),
    %% sticky mod check
    false = code:is_sticky(nonexistent_mod_w4a),
    {
        Ext, Mode, CovSup, CovMode0,
        HasAdded, HasAfterDel,
        IsLoadedSelf, Md5Self =:= BeamMd5, is_binary(ExpChunk), byte_size(ObjBin) > 0,
        length(code:module_info(exports))
    }.

test_code_server() ->
    Mode = code_server:get_mode(),
    IsL = element(1, code_server:is_loaded(?MODULE)),
    IsS = code_server:is_sticky(nonexistent_mod_w4a),
    Abs = code_server:absname("/tmp/demo"),
    {Mode, IsL, IsS, Abs, length(code_server:module_info(exports))}.

test_wrap_log_reader() ->
    Base = "/tmp/w4a_wrap_test",
    F1 = Base ++ ".1",
    F2 = Base ++ ".2",
    FIdx = Base ++ ".idx",
    FSiz = Base ++ ".siz",
    %% Write 2 genuine OTP internal wrap disk_log files (LOGMAGIC + CLOSED + items)
    MkItem = fun(Term) ->
        B = term_to_binary(Term),
        Sz = byte_size(B),
        <<Sz:32/big, 203500599:32/big, B/binary>>
    end,
    Hdr = <<1, 2, 3, 4, 99, 88, 77, 11>>,
    ok = file:write_file(F1, <<Hdr/binary, (MkItem({ev, 1}))/binary, (MkItem({ev, 2}))/binary>>),
    ok = file:write_file(F2, <<Hdr/binary, (MkItem({ev, 3}))/binary>>),
    ok = file:write_file(FSiz, <<2, 1024:64/big, 2:32/big>>),
    ok = file:write_file(FIdx, <<0,0,0,0,0,2, 0,0,0,1, 0,0,0,0,0,0,0,2, 0,0,0,0,0,0,0,1>>),
    {ok, C0} = wrap_log_reader:open(Base, 1),
    {C1, Terms1} = wrap_log_reader:chunk(C0),
    {C2, eof} = wrap_log_reader:chunk(C1),
    ok = wrap_log_reader:close(C2),
    %% Open single file 2
    {ok, D0} = wrap_log_reader:open(Base, 2),
    {D1, Terms2} = wrap_log_reader:chunk(D0),
    {D2, eof} = wrap_log_reader:chunk(D1),
    ok = wrap_log_reader:close(D2),
    _ = file:delete(F1),
    _ = file:delete(F2),
    _ = file:delete(FIdx),
    _ = file:delete(FSiz),
    {Terms1, Terms2, length(wrap_log_reader:module_info(exports))}.

test_logger_config() ->
    Ints = [logger_config:level_to_int(L) || L <- [none, emergency, alert, critical, error, warning, notice, info, debug, all]],
    Tid = logger_config:new(w4a_logger_cfg_tab),
    true = logger_config:create(Tid, primary, #{level => notice}),
    true = logger_config:create(Tid, my_h, #{id => my_h, level => warning}),
    Ex1 = logger_config:exist(Tid, my_h),
    {ok, #{id := my_h, level := warning}} = logger_config:get(Tid, my_h),
    {ok, #{id := my_h}} = logger_config:get(Tid, my_h, error),
    ErrLow = logger_config:get(Tid, my_h, debug),
    AllH = logger_config:get(Tid),
    ok = logger_config:set_module_level([w4a_demo_mod], debug),
    AllowModDbg = logger_config:allow(debug, w4a_demo_mod),
    ModLvls = logger_config:get_module_level(),
    HasDemoMod = lists:member({w4a_demo_mod, debug}, ModLvls),
    ok = logger_config:unset_module_level([w4a_demo_mod]),
    true = logger_config:delete(Tid, my_h),
    ExAfter = logger_config:exist(Tid, my_h),
    true = ets:delete(Tid),
    {
        Ints, Ex1, ErrLow, length(AllH),
        AllowModDbg, HasDemoMod, ExAfter,
        length(logger_config:module_info(exports))
    }.

test_logger_formatter() ->
    CB = logger_formatter:behaviour_info(callbacks),
    Chk = logger_formatter:check_config(#{single_line => true, template => [level, ": ", msg, "\n"]}),
    F1 = iolist_to_binary(logger_formatter:format(
        #{level => info, msg => {string, "hello"}, meta => #{}},
        #{template => [level, ": ", msg, "\n"]}
    )),
    F2 = iolist_to_binary(logger_formatter:format(
        #{level => warning, msg => {"val=~p", [42]}, meta => #{tag => demo}},
        #{template => ["[", level, " ", {tag, [tag], ["none"]}, "] ", msg, "\n"]}
    )),
    F3 = iolist_to_binary(logger_formatter:format(
        #{level => error, msg => {string, "line1\nline2"}, meta => #{}},
        #{single_line => true, template => [level, ": ", msg, "\n"]}
    )),
    {CB, Chk, F1, F2, F3, length(logger_formatter:module_info(exports))}.

test_logger_simple_h() ->
    Cfg = #{id => simple, config => #{}},
    {ok, Cfg} = logger_simple_h:adding_handler(Cfg),
    ok = logger_simple_h:removing_handler(Cfg),
    {ok, length(logger_simple_h:module_info(exports))}.

test_logger_sup() ->
    Init = logger_sup:init([]),
    {Init, length(logger_sup:module_info(exports))}.
