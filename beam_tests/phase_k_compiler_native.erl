%% Phase K: Pure-Rattle Erlang-to-BEAM Compiler (`compile`, `erl_compile`, `erl_compile_server`, `escript`).
%% Differential-tested `=:=` vs real OTP 29.2 with ZERO OTP stdlib/ebin or kernel/ebin on the code path!
-module(phase_k_compiler_native).
-export([
    test_compile_file_and_run/0,
    test_compile_forms_and_disk_beam/0,
    test_erl_compile_and_server/0,
    test_escript_create_extract/0,
    emit_cross_vm_beam/0
]).

sample_source() ->
    <<"-module(rattle_compiled_demo).\n"
      "-export([fact/1, classify/1, map_ops/1, rec_ops/1, lambda_lc/2, try_div/2, ping_pong/1]).\n"
      "-define(BONUS, 100).\n"
      "-record(pt, {x = 0, y = 0}).\n"
      "\n"
      "fact(N) -> fact_acc(N, 1).\n"
      "fact_acc(0, Acc) -> Acc;\n"
      "fact_acc(N, Acc) when N > 0 -> fact_acc(N - 1, N * Acc).\n"
      "\n"
      "classify(X) when is_integer(X), X < 0 -> neg;\n"
      "classify(0) -> zero;\n"
      "classify(X) when is_integer(X), X > 0 -> pos;\n"
      "classify({ok, V}) -> {got, V};\n"
      "classify([H | T]) -> {list, H, length(T)};\n"
      "classify(_) -> other.\n"
      "\n"
      "map_ops(#{a := A, b := B} = M) ->\n"
      "    M2 = M#{sum => A + B + ?BONUS},\n"
      "    {maps:get(sum, M2), map_size(M2)}.\n"
      "\n"
      "rec_ops(V) ->\n"
      "    P = #pt{x = V, y = V * 2},\n"
      "    {P#pt.x, P#pt.y}.\n"
      "\n"
      "lambda_lc(Mult, List) ->\n"
      "    F = fun(X) -> X * Mult end,\n"
      "    Mapped = lists:map(F, List),\n"
      "    [Y + 1 || Y <- Mapped, Y > 4].\n"
      "\n"
      "try_div(A, B) ->\n"
      "    try A div B of\n"
      "        Q -> {ok, Q}\n"
      "    catch\n"
      "        error:badarith -> div_by_zero\n"
      "    end.\n"
      "\n"
      "ping_pong(Val) ->\n"
      "    Self = self(),\n"
      "    Pid = spawn(fun() ->\n"
      "        receive\n"
      "            {ping, From, X} -> From ! {pong, X + ?BONUS}\n"
      "        end\n"
      "    end),\n"
      "    Pid ! {ping, Self, Val},\n"
      "    receive\n"
      "        {pong, R} -> R\n"
      "    after 2000 -> timeout\n"
      "    end.\n">>.

test_compile_file_and_run() ->
    Path = "/tmp/rattle_compiled_demo.erl",
    ok = file:write_file(Path, sample_source()),
    {ok, rattle_compiled_demo, BeamBin} = compile:file(Path, [binary]),
    {module, rattle_compiled_demo} = code:load_binary(rattle_compiled_demo, Path, BeamBin),
    F10 = rattle_compiled_demo:fact(10),
    Cl = {
        rattle_compiled_demo:classify(-5),
        rattle_compiled_demo:classify(0),
        rattle_compiled_demo:classify(7),
        rattle_compiled_demo:classify({ok, 42}),
        rattle_compiled_demo:classify([a, b, c]),
        rattle_compiled_demo:classify(atom)
    },
    Mp = rattle_compiled_demo:map_ops(#{a => 10, b => 20}),
    Rc = rattle_compiled_demo:rec_ops(7),
    Lc = rattle_compiled_demo:lambda_lc(3, [1, 2, 3, 4]),
    Td = {rattle_compiled_demo:try_div(20, 4), rattle_compiled_demo:try_div(10, 0)},
    Pp = rattle_compiled_demo:ping_pong(23),
    HasMi = lists:member({fact, 1}, rattle_compiled_demo:module_info(exports)),
    _ = file:delete(Path),
    {F10, Cl, Mp, Rc, Lc, Td, Pp, HasMi}.

test_compile_forms_and_disk_beam() ->
    %% 1. compile:forms/2 from AST
    Forms = [
        {attribute, 1, module, rattle_forms_mod},
        {attribute, 2, export, [{add, 2}, {sub, 2}]},
        {function, 3, add, 2, [
            {clause, 3, [{var, 3, 'A'}, {var, 3, 'B'}], [], [
                {op, 3, '+', {var, 3, 'A'}, {var, 3, 'B'}}
            ]}
        ]},
        {function, 4, sub, 2, [
            {clause, 4, [{var, 4, 'A'}, {var, 4, 'B'}], [], [
                {op, 4, '-', {var, 4, 'A'}, {var, 4, 'B'}}
            ]}
        ]},
        {eof, 5}
    ],
    {ok, rattle_forms_mod, Bin1} = compile:forms(Forms, [binary]),
    {module, rattle_forms_mod} = code:load_binary(rattle_forms_mod, "rattle_forms_mod.erl", Bin1),
    R1 = {rattle_forms_mod:add(19, 23), rattle_forms_mod:sub(50, 8)},

    %% 2. compile:file/2 writing .beam to disk + beam_lib inspection
    SrcPath = "/tmp/rattle_disk_mod.erl",
    BeamPath = "/tmp/rattle_disk_mod.beam",
    ok = file:write_file(SrcPath, <<"-module(rattle_disk_mod).\n-export([sq/1]).\nsq(X) -> X * X.\n">>),
    {ok, rattle_disk_mod} = compile:file(SrcPath, [{outdir, "/tmp"}]),
    {ok, {rattle_disk_mod, [{exports, Exps}]}} = beam_lib:chunks(BeamPath, [exports]),
    HasSq = lists:member({sq, 1}, Exps),
    {ok, DiskBin} = file:read_file(BeamPath),
    {module, rattle_disk_mod} = code:load_binary(rattle_disk_mod, BeamPath, DiskBin),
    Sq9 = rattle_disk_mod:sq(9),
    _ = file:delete(SrcPath),
    _ = file:delete(BeamPath),
    {R1, HasSq, Sq9}.

test_erl_compile_and_server() ->
    SrcPath = "/tmp/rattle_ec_mod.erl",
    BeamPath = "/tmp/rattle_ec_mod.beam",
    ok = file:write_file(SrcPath, <<"-module(rattle_ec_mod).\n-export([triple/1]).\ntriple(X) -> X * 3.\n">>),
    ok = erl_compile:compile(["-o", "/tmp", SrcPath], "/tmp"),
    {ok, Bin} = file:read_file(BeamPath),
    {module, rattle_ec_mod} = code:load_binary(rattle_ec_mod, BeamPath, Bin),
    T7 = rattle_ec_mod:triple(7),
    _ = file:delete(SrcPath),
    _ = file:delete(BeamPath),
    {T7, length(erl_compile:module_info(exports)), length(erl_compile_server:module_info(exports))}.

test_escript_create_extract() ->
    EsPath = "/tmp/rattle_test.escript",
    SrcBody = <<"main(_) -> ok.\n">>,
    {ok, EsBin} = escript:create(binary, [shebang, {comment, "demo"}, {emu_args, "-noshell"}, {source, SrcBody}]),
    ok = escript:create(EsPath, [shebang, {comment, "demo"}, {emu_args, "-noshell"}, {source, SrcBody}]),
    {ok, Sections} = escript:extract(EsPath, []),
    GotSrc = proplists:get_value(source, Sections),
    _ = file:delete(EsPath),
    {is_binary(EsBin), GotSrc =:= SrcBody, length(escript:module_info(exports)), length(compile:module_info(exports))}.

emit_cross_vm_beam() ->
    Path = "/tmp/rattle_compiled_demo.erl",
    ok = file:write_file(Path, sample_source()),
    {ok, rattle_compiled_demo} = compile:file(Path, [{outdir, "/tmp"}]),
    _ = file:delete(Path),
    ok.
