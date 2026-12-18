-module(phase_e_otp_app).
-export([
    test_gen_server_unmodified/0,
    test_supervisor_unmodified/0,
    test_more_stdlib/0
]).

%% Runs REAL unmodified OTP 29.2 `gen_server.beam` + `gen.beam` + `proc_lib.beam`!
test_gen_server_unmodified() ->
    {ok, Pid} = gen_server:start_link(otp_counter_srv, 100, []),
    V0 = gen_server:call(Pid, get),
    V1 = gen_server:call(Pid, {inc, 5}),
    V2 = gen_server:call(Pid, {inc, 37}),
    ok = gen_server:stop(Pid),
    AliveAfter = is_process_alive(Pid),
    {V0, V1, V2, AliveAfter}.

%% Runs REAL unmodified OTP 29.2 `supervisor.beam` + `gen_server.beam` with
%% real one_for_one let-it-crash worker restart!
test_supervisor_unmodified() ->
    {ok, SupPid} = otp_counter_sup:start_link(),
    V1 = otp_counter_srv:inc(5),
    V2 = otp_counter_srv:inc(7),
    OldPid = whereis(otp_counter_srv),
    Ref = monitor(process, OldPid),
    exit(OldPid, kill),
    receive {'DOWN', Ref, process, OldPid, killed} -> ok end,
    %% Wait briefly until supervisor restarts otp_counter_srv with a fresh Pid
    NewPid = wait_restarted(OldPid, 50),
    V3 = otp_counter_srv:get(NewPid),
    V4 = otp_counter_srv:inc(3),
    exit(SupPid, shutdown),
    {V1, V2, OldPid =/= NewPid, V3, V4}.

wait_restarted(OldPid, 0) -> whereis(otp_counter_srv);
wait_restarted(OldPid, N) ->
    case whereis(otp_counter_srv) of
        undefined ->
            receive after 1 -> wait_restarted(OldPid, N - 1) end;
        OldPid ->
            receive after 1 -> wait_restarted(OldPid, N - 1) end;
        NewPid ->
            NewPid
    end.

%% Additional pure OTP 29.2 stdlib modules: calendar, io_lib, erl_scan, erl_parse,
%% erl_eval, erl_bits, filename, lists/proplists/maps combos, etc.
test_more_stdlib() ->
    Days = calendar:date_to_gregorian_days({2026, 12, 18}),
    DateBack = calendar:gregorian_days_to_date(Days),
    DOW = calendar:day_of_the_week({2026, 12, 18}),
    Fmt = lists:flatten(io_lib:format("~s=~p", ["ans", 42])),
    {ok, Toks, _} = erl_scan:string("10 + 32."),
    {ok, Exprs} = erl_parse:parse_exprs(Toks),
    {value, EvalRes, _} = erl_eval:exprs(Exprs, []),
    Joined = filename:join(["/a", "b", "c.erl"]),
    Base = filename:basename(Joined, ".erl"),
    {DateBack, DOW, Fmt, EvalRes, Joined, Base}.
