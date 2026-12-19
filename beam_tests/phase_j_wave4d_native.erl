-module(phase_j_wave4d_native).
-export([
    test_file_io_and_server/0,
    test_raw_file_io_layers/0,
    test_file_consult_eval_script/0,
    test_file_full_ops/0,
    test_io_full_protocol/0
]).

%% 1. `file_io_server` (4/4) + `file_server` (10/10)
test_file_io_and_server() ->
    FE1 = file_server:format_error(enoent),
    FE2 = file_io_server:format_error(enoent),
    CAF1 = file_io_server:count_and_find(<<"hello\nworld">>, 10, unicode),
    CAF2 = file_io_server:count_and_find(<<"hello\nworld">>, 3, unicode),
    Path = "/tmp/w4d_fsrv_native.txt",
    {ok, Pid} = file_io_server:start(self(), Path, [write]),
    ok = io:put_chars(Pid, "line1\nline2\n"),
    ok = file:close(Pid),
    {ok, PidR} = file_io_server:start(self(), Path, [read]),
    L1 = io:get_line(PidR, ""),
    L2 = io:get_line(PidR, ""),
    L3 = io:get_line(PidR, ""),
    ok = file:close(PidR),
    ok = file:delete(Path),
    {
        FE1, FE2, CAF1, CAF2, L1, L2, L3,
        length(file_io_server:module_info(exports)),
        length(file_server:module_info(exports))
    }.

%% 2. `raw_file_io_deflate` (5/5), `raw_file_io_inflate` (6/6), `raw_file_io_list` (19/19),
%%    `raw_file_io_compressed` (19/19), `raw_file_io_delayed` (24/24)
test_raw_file_io_layers() ->
    CB1 = raw_file_io_deflate:callback_mode(),
    CB2 = raw_file_io_inflate:callback_mode(),
    CB3 = raw_file_io_delayed:callback_mode(),
    %% List layer
    P1 = "/tmp/w4d_layer_list.txt",
    ok = file:write_file(P1, <<"abcdef">>),
    {ok, FList} = raw_file_io:open(P1, [read]),
    {ok, "abc"} = file:read(FList, 3),
    ok = file:close(FList),
    ok = file:delete(P1),
    %% Compressed layer (real gzip write + read!)
    P2 = "/tmp/w4d_layer_comp.gz",
    {ok, FW} = raw_file_io:open(P2, [write, compressed, binary]),
    ok = file:write(FW, <<"hello-native-rattle-gzip">>),
    ok = file:close(FW),
    %% Verify on-disk bytes actually start with gzip magic 0x1f 0x8b!
    {ok, <<16#1f, 16#8b, _/binary>>} = file:read_file(P2),
    {ok, FR} = raw_file_io:open(P2, [read, compressed, binary]),
    {ok, Uncomp} = file:read(FR, 100),
    ok = file:close(FR),
    ok = file:delete(P2),
    %% Delayed layer
    P3 = "/tmp/w4d_layer_del.bin",
    {ok, FD} = raw_file_io:open(P3, [write, delayed_write, binary]),
    ok = file:write(FD, <<"delayed-ok">>),
    ok = file:close(FD),
    {ok, DelRead} = file:read_file(P3),
    ok = file:delete(P3),
    {
        CB1, CB2, CB3, Uncomp, DelRead,
        length(raw_file_io_deflate:module_info(exports)),
        length(raw_file_io_inflate:module_info(exports)),
        length(raw_file_io_list:module_info(exports)),
        length(raw_file_io_compressed:module_info(exports)),
        length(raw_file_io_delayed:module_info(exports))
    }.

%% 3. `file:consult/1`, `path_consult/2`, `eval/1,2`, `path_eval/2,3`, `script/1,2`, `path_script/2,3`
test_file_consult_eval_script() ->
    PC = "/tmp/w4d_consult.txt",
    PS = "/tmp/w4d_script.txt",
    ok = file:write_file(PC, <<"% comment\n{demo, 42, -7}.\n[1, 2, 3].\n#{k => <<\"val\">>}.\n">>),
    ok = file:write_file(PS, <<"A = X + 10,\nA * 2.\n">>),
    {ok, Terms} = file:consult(PC),
    {ok, Terms2, PC2} = file:path_consult(["/tmp"], "w4d_consult.txt"),
    Bindings = [{'X', 5}],
    ok = file:eval(PS, Bindings),
    {ok, PS2} = file:path_eval(["/tmp"], "w4d_script.txt", Bindings),
    {ok, Val} = file:script(PS, Bindings),
    {ok, Val2, PS3} = file:path_script(["/tmp"], "w4d_script.txt", Bindings),
    ok = file:delete(PC),
    ok = file:delete(PS),
    {Terms, Terms =:= Terms2, PC2, PS2, Val, Val2, PS3}.

%% 4. `file` (69/69 — PROMOTED PARTIAL -> FULL!)
test_file_full_ops() ->
    Dir = "/tmp/w4d_dir_r",
    Sub = Dir ++ "/sub",
    _ = file:del_dir_r(Dir),
    ok = file:make_dir(Dir),
    ok = file:make_dir(Sub),
    F1 = Sub ++ "/a.txt",
    F2 = Sub ++ "/b.txt",
    ok = file:write_file(F1, <<"copy-me">>),
    {ok, 7} = file:copy(F1, F2),
    {ok, <<"copy-me">>} = file:read_file(F2),
    {ok, Fd, FullOpen} = file:path_open([Sub], "b.txt", [read, binary]),
    IsPid = is_pid(Fd),
    {ok, <<"copy-me">>} = file:read(Fd, 20),
    ok = file:close(Fd),
    ok = file:del_dir_r(Dir),
    {error, enoent} = file:read_file(F1),
    {
        file:format_error(enoent),
        file:format_error(badarg),
        file:format_error(terminated),
        file:native_name_encoding(),
        IsPid, FullOpen,
        length(file:module_info(exports))
    }.

%% 5. `io` (53/53 — PROMOTED PARTIAL -> FULL!)
io_mock_srv(Acc, Lines) ->
    receive
        {io_request, From, ReplyAs, {put_chars, _Enc, Chars}} ->
            Bin = unicode:characters_to_binary(Chars),
            From ! {io_reply, ReplyAs, ok},
            io_mock_srv(<<Acc/binary, Bin/binary>>, Lines);
        {io_request, From, ReplyAs, {put_chars, _Enc, M, F, A}} ->
            Bin = unicode:characters_to_binary(apply(M, F, A)),
            From ! {io_reply, ReplyAs, ok},
            io_mock_srv(<<Acc/binary, Bin/binary>>, Lines);
        {io_request, From, ReplyAs, {get_line, _Enc, _Prompt}} ->
            case Lines of
                [L | Rest] ->
                    From ! {io_reply, ReplyAs, L},
                    io_mock_srv(Acc, Rest);
                [] ->
                    From ! {io_reply, ReplyAs, eof},
                    io_mock_srv(Acc, [])
            end;
        {done, Caller} ->
            Caller ! {io_res, Acc}
    end.

test_io_full_protocol() ->
    %% Custom BEAM io_server process
    Srv = spawn(fun() -> io_mock_srv(<<>>, ["first\n", "second\n"]) end),
    ok = io:put_chars(Srv, "A:"),
    ok = io:format(Srv, "~p", [99]),
    ok = io:fwrite(Srv, "/~s", ["ok"]),
    ok = io:write(Srv, {x, 1}),
    ok = io:nl(Srv),
    L1 = io:get_line(Srv, ""),
    L2 = io:get_line(Srv, ""),
    EofLine = io:get_line(Srv, ""),
    Srv ! {done, self()},
    Out = receive {io_res, B} -> B after 500 -> timeout end,
    %% File-backed io:* round-trip (format, get_line, read, fread!)
    Path = "/tmp/w4d_io_file.txt",
    {ok, FW} = file:open(Path, [write]),
    ok = io:format(FW, "hello ~p~n", [77]),
    ok = io:put_chars(FW, "{ok, 123}.\n42 hi\n"),
    ok = file:close(FW),
    {ok, FR} = file:open(Path, [read]),
    FileLine = io:get_line(FR, ""),
    {ok, ParsedTerm} = io:read(FR, ""),
    {ok, FreadRes} = io:fread(FR, "", "~d ~s"),
    ok = file:close(FR),
    ok = file:delete(Path),
    {
        Out, L1, L2, EofLine, FileLine, ParsedTerm, FreadRes,
        io:printable_range(),
        length(io:module_info(exports))
    }.
