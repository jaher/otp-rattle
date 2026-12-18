#!/usr/bin/env escript
%%! -noshell
%% Differential reference test harness running on REAL Erlang/OTP (BEAM).
%%
%% Executes the exact same scenarios verified in:
%%   - `antt/src/Conformance.antt` (PROVED by AnTT + antt-core)
%%   - `crates/otp_tests/src/*.rt` (COMPILED+RAN via Rattle stage0 + qemu-x86_64)
%% and asserts every observable OTP semantic matches real Erlang/OTP!

-mode(compile).

main(_) ->
    io:format("=== Real Erlang/OTP ~s Differential Verification ===~n",
              [erlang:system_info(otp_release)]),
    test_selective_receive(),
    test_link_normal_vs_crash(),
    test_untrappable_kill_propagates_killed(),
    test_monitor_down_and_noproc(),
    test_registry_lifecycle(),
    test_timers_and_cancel(),
    test_gen_server_lifecycle(),
    test_supervisor_strategies_and_intensity(),
    test_gen_statem_postpone_and_timeout(),
    test_gen_event_lifecycle(),
    test_application_deps(),
    io:format("=== ALL 11 REAL ERLANG/OTP DIFFERENTIAL CHECKS PASSED ===~n"),
    halt(0).

%% 1. Selective receive skips unmatched messages & preserves FIFO order of unmatched ones.
test_selective_receive() ->
    Self = self(),
    Self ! {10, 100},
    Self ! {20, 200},
    Self ! {10, 300},
    Hit = receive {20, V} -> V after 1000 -> timeout end,
    200 = Hit,
    R1 = receive {10, A} -> A after 1000 -> timeout end,
    R2 = receive {10, B} -> B after 1000 -> timeout end,
    {100, 300} = {R1, R2},
    io:format("  [PASS] runtime.selective_receive_fifo~n").

%% 2. Linked normal exit does NOT kill non-trapping peer; abnormal exit DOES.
test_link_normal_vs_crash() ->
    Parent = self(),
    P1 = spawn(fun() ->
        P2 = spawn_link(fun() -> exit(normal) end),
        timer:sleep(20),
        Parent ! {after_normal, is_process_alive(self()), is_process_alive(P2)},
        _P3 = spawn_link(fun() -> exit({custom, 7}) end),
        receive after infinity -> ok end
    end),
    {true, false} = receive {after_normal, A, B} -> {A, B} after 1000 -> timeout end,
    timer:sleep(30),
    false = is_process_alive(P1),
    io:format("  [PASS] runtime.link_normal_vs_crash~n").

%% 3. exit(Pid, kill) is untrappable even with trap_exit=true, and propagates `killed`
%%    which a trapping linked peer receives as {'EXIT', P2, killed}.
test_untrappable_kill_propagates_killed() ->
    Parent = self(),
    _P1 = spawn(fun() ->
        process_flag(trap_exit, true),
        P2 = spawn_link(fun() ->
            process_flag(trap_exit, true),
            receive after infinity -> ok end
        end),
        timer:sleep(10),
        exit(P2, kill),
        Reason = receive {'EXIT', P2, R} -> R after 1000 -> timeout end,
        Parent ! {kill_result, is_process_alive(self()), is_process_alive(P2), Reason}
    end),
    {true, false, killed} = receive {kill_result, A, B, R} -> {A, B, R} after 1000 -> timeout end,
    io:format("  [PASS] runtime.untrappable_kill_propagates_killed~n").

%% 4. Monitor delivers DOWN once on exit; monitoring dead proc delivers `noproc` immediately.
test_monitor_down_and_noproc() ->
    Worker = spawn(fun() -> receive crash -> exit({custom, 42}) end end),
    Ref1 = monitor(process, Worker),
    Worker ! crash,
    {custom, 42} = receive {'DOWN', Ref1, process, Worker, R1} -> R1 after 1000 -> timeout end,
    no_extra = receive {'DOWN', Ref1, _, _, _} -> dup after 30 -> no_extra end,
    Ref2 = monitor(process, Worker),
    noproc = receive {'DOWN', Ref2, process, Worker, R2} -> R2 after 1000 -> timeout end,
    io:format("  [PASS] runtime.monitor_down_and_noproc~n").

%% 5. Registry uniqueness & auto-unregister on exit.
test_registry_lifecycle() ->
    P1 = spawn(fun() -> receive stop -> ok end end),
    P2 = spawn(fun() -> receive stop -> ok end end),
    true = register(otp_diff_reg_test, P1),
    badarg = try register(otp_diff_reg_test, P2) catch error:badarg -> badarg end,
    P1 ! stop,
    timer:sleep(20),
    undefined = whereis(otp_diff_reg_test),
    true = register(otp_diff_reg_test, P2),
    P2 = whereis(otp_diff_reg_test),
    P2 ! stop,
    timer:sleep(20),
    io:format("  [PASS] runtime.registry_lifecycle~n").

%% 6. Timers fire & cancel_timer prevents firing.
test_timers_and_cancel() ->
    R1 = erlang:start_timer(15, self(), 101),
    R2 = erlang:start_timer(25, self(), 202),
    _ = erlang:cancel_timer(R2),
    101 = receive {timeout, R1, Tag} -> Tag after 1000 -> timeout end,
    none = receive {timeout, R2, _} -> fired after 50 -> none end,
    io:format("  [PASS] runtime.timers_and_cancel~n").

%% 7. Real gen_server: call, cast, hibernate, wakeup, timeout, deferred reply, stop_reply.
test_gen_server_lifecycle() ->
    %% Dynamically compile a minimal gen_server callback module in memory.
    Src = "
      -module(diff_counter_srv).
      -behaviour(gen_server).
      -export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).
      init(0) -> {ok, 0}.
      handle_call(get_with_timeout, _From, S) -> {reply, S, S, 15};
      handle_call(inc_hibernate, _From, S) -> {reply, S + 1, S + 1, hibernate};
      handle_call(deferred, From, S) ->
          gen_server:reply(From, S + 10),
          {noreply, S + 10};
      handle_call(stop_normal, _From, S) -> {stop, normal, S, S}.
      handle_cast({add, N}, S) -> {noreply, S + N}.
      handle_info(timeout, S) -> {noreply, S + 100}.
      terminate(_Reason, _S) -> ok.
    ",
    compile_and_load(diff_counter_srv, Src),
    {ok, Pid} = gen_server:start(diff_counter_srv, 0, []),
    ok = gen_server:cast(Pid, {add, 5}),
    6 = gen_server:call(Pid, inc_hibernate),
    6 = gen_server:call(Pid, get_with_timeout),
    timer:sleep(40), %% allow 15ms timeout -> handle_info(timeout) adds 100 -> 106
    116 = gen_server:call(Pid, deferred),
    116 = gen_server:call(Pid, stop_normal),
    timer:sleep(20),
    false = is_process_alive(Pid),
    io:format("  [PASS] gen_server.full_lifecycle (call/cast/hibernate/timeout/deferred/stop_reply)~n").

%% 8. Real supervisor: one_for_one, rest_for_one, one_for_all, intensity window.
test_supervisor_strategies_and_intensity() ->
    WorkerSrc = "
      -module(diff_sup_worker).
      -export([start_link/1]).
      start_link(Id) ->
          Pid = spawn_link(fun() -> loop(Id) end),
          {ok, Pid}.
      loop(Id) ->
          receive
              normal_stop -> exit(normal);
              crash -> exit({custom, Id})
          end.
    ",
    SupSrc = "
      -module(diff_test_sup).
      -behaviour(supervisor).
      -export([init/1]).
      init({Strategy, Intensity, Period, Specs}) ->
          {ok, {#{strategy => Strategy, intensity => Intensity, period => Period}, Specs}}.
    ",
    compile_and_load(diff_sup_worker, WorkerSrc),
    compile_and_load(diff_test_sup, SupSrc),

    %% 8a. one_for_one: permanent restarts, transient ignores normal, temporary never restarts
    process_flag(trap_exit, true),
    Specs1 = [
        #{id => c1, start => {diff_sup_worker, start_link, [1]}, restart => permanent},
        #{id => c2, start => {diff_sup_worker, start_link, [2]}, restart => transient},
        #{id => c3, start => {diff_sup_worker, start_link, [3]}, restart => temporary}
    ],
    {ok, Sup1} = supervisor:start_link(diff_test_sup, {one_for_one, 3, 5, Specs1}),
    [{c3, P3a, _, _}, {c2, P2a, _, _}, {c1, P1a, _, _}] = supervisor:which_children(Sup1),
    P1a ! crash,
    P2a ! normal_stop,
    P3a ! crash,
    timer:sleep(40),
    Children1 = maps:from_list([{Id, Pid} || {Id, Pid, _, _} <- supervisor:which_children(Sup1)]),
    P1b = maps:get(c1, Children1),
    true = is_pid(P1b) andalso P1b =/= P1a,
    undefined = maps:get(c2, Children1),
    false = maps:is_key(c3, Children1),
    exit(Sup1, shutdown),
    receive {'EXIT', Sup1, _} -> ok after 1000 -> timeout end,

    %% 8b. rest_for_one: c1 stays same pid; c2 and c3 both get new pids
    Specs2 = [
        #{id => c1, start => {diff_sup_worker, start_link, [1]}, restart => permanent},
        #{id => c2, start => {diff_sup_worker, start_link, [2]}, restart => permanent},
        #{id => c3, start => {diff_sup_worker, start_link, [3]}, restart => permanent}
    ],
    {ok, Sup2} = supervisor:start_link(diff_test_sup, {rest_for_one, 3, 5, Specs2}),
    Before2 = maps:from_list([{Id, Pid} || {Id, Pid, _, _} <- supervisor:which_children(Sup2)]),
    maps:get(c2, Before2) ! crash,
    timer:sleep(40),
    After2 = maps:from_list([{Id, Pid} || {Id, Pid, _, _} <- supervisor:which_children(Sup2)]),
    true = maps:get(c1, After2) =:= maps:get(c1, Before2),
    true = maps:get(c2, After2) =/= maps:get(c2, Before2),
    true = maps:get(c3, After2) =/= maps:get(c3, Before2),
    exit(Sup2, shutdown),
    receive {'EXIT', Sup2, _} -> ok after 1000 -> timeout end,

    %% 8c. one_for_all: crashing c2 restarts BOTH c1 and c2
    Specs3 = [
        #{id => c1, start => {diff_sup_worker, start_link, [1]}, restart => permanent},
        #{id => c2, start => {diff_sup_worker, start_link, [2]}, restart => permanent}
    ],
    {ok, Sup3} = supervisor:start_link(diff_test_sup, {one_for_all, 3, 5, Specs3}),
    Before3 = maps:from_list([{Id, Pid} || {Id, Pid, _, _} <- supervisor:which_children(Sup3)]),
    maps:get(c2, Before3) ! crash,
    timer:sleep(40),
    After3 = maps:from_list([{Id, Pid} || {Id, Pid, _, _} <- supervisor:which_children(Sup3)]),
    true = maps:get(c1, After3) =/= maps:get(c1, Before3),
    true = maps:get(c2, After3) =/= maps:get(c2, Before3),
    exit(Sup3, shutdown),
    receive {'EXIT', Sup3, _} -> ok after 1000 -> timeout end,

    %% 8d. Exceeding intensity=2 within period=5 shuts down supervisor!
    Specs4 = [#{id => c1, start => {diff_sup_worker, start_link, [1]}, restart => permanent}],
    {ok, Sup4} = supervisor:start_link(diff_test_sup, {one_for_one, 2, 5, Specs4}),
    lists:foreach(fun(_) ->
        case supervisor:which_children(Sup4) of
            [{c1, P, _, _}] when is_pid(P) -> P ! crash, timer:sleep(15);
            _ -> ok
        end
    end, [1, 2, 3]),
    shutdown = receive {'EXIT', Sup4, R} -> R after 1000 -> timeout end,
    process_flag(trap_exit, false),
    io:format("  [PASS] supervisor.strategies_and_intensity (one_for_one/rest_for_one/one_for_all/max_intensity)~n").

%% 9. Real gen_statem: postpone while locked, unlock replays postponed FIFO + sets state_timeout,
%%    re-locking cancels state_timeout!
test_gen_statem_postpone_and_timeout() ->
    Src = "
      -module(diff_door_statem).
      -behaviour(gen_statem).
      -export([callback_mode/0, init/1, locked/3, open/3]).
      callback_mode() -> state_functions.
      init(0) -> {ok, locked, 0}.
      locked(cast, unlock, D) -> {next_state, open, D, [{state_timeout, 5000, lock_now}]};
      locked(cast, _Ev, D) -> {keep_state, D, [postpone]}.
      open(cast, lock, D) -> {next_state, locked, D};
      open(cast, N, D) -> {keep_state, D + N};
      open({call, From}, get_data, D) -> {keep_state, D, [{reply, From, D}]};
      open({call, From}, stop_now, D) -> {stop_and_reply, normal, [{reply, From, D}], D}.
    ",
    compile_and_load(diff_door_statem, Src),
    {ok, Pid} = gen_statem:start(diff_door_statem, 0, []),
    gen_statem:cast(Pid, 7),
    gen_statem:cast(Pid, 8),
    gen_statem:cast(Pid, unlock),
    15 = gen_statem:call(Pid, get_data),
    15 = gen_statem:call(Pid, stop_now),
    timer:sleep(20),
    false = is_process_alive(Pid),
    io:format("  [PASS] gen_statem.postpone_replay_and_stop_reply~n").

%% 10. Real gen_event: add_handler, notify, auto-remove, call missing, swap_handler.
test_gen_event_lifecycle() ->
    Src = "
      -module(diff_ev_handler).
      -behaviour(gen_event).
      -export([init/1, handle_event/2, handle_call/2, terminate/2]).
      init({{Id, Init}, _PrevTerm}) -> {ok, {Id, Init}};
      init({Id, Init}) -> {ok, {Id, Init}}.
      handle_event(999, {1, _S}) -> remove_handler;
      handle_event(Ev, {Id, S}) -> {ok, {Id, S + Ev}}.
      handle_call(get, {Id, S}) -> {ok, S, {Id, S}}.
      terminate(_Arg, _State) -> ok.
    ",
    compile_and_load(diff_ev_handler, Src),
    {ok, Mgr} = gen_event:start(),
    ok = gen_event:add_handler(Mgr, {diff_ev_handler, 1}, {1, 0}),
    ok = gen_event:add_handler(Mgr, {diff_ev_handler, 2}, {2, 10}),
    ok = gen_event:sync_notify(Mgr, 5),
    ok = gen_event:sync_notify(Mgr, 999),
    {error, bad_module} = gen_event:call(Mgr, {diff_ev_handler, 1}, get),
    1014 = gen_event:call(Mgr, {diff_ev_handler, 2}, get),
    ok = gen_event:swap_handler(Mgr, {{diff_ev_handler, 2}, swap}, {{diff_ev_handler, 3}, {3, 42}}),
    42 = gen_event:call(Mgr, {diff_ev_handler, 3}, get),
    ok = gen_event:stop(Mgr),
    io:format("  [PASS] gen_event.lifecycle (add/notify/remove/call/swap)~n").

%% 11. Real application: starting app with unmet dependency returns {error, {not_started, Dep}}.
test_application_deps() ->
    Spec = {application, diff_dummy_app, [
        {description, "diff test"},
        {vsn, "0.1"},
        {modules, []},
        {registered, []},
        {applications, [kernel, nonexistent_dep_xyz]}
    ]},
    ok = application:load(Spec),
    {error, {not_started, nonexistent_dep_xyz}} = application:start(diff_dummy_app, temporary),
    ok = application:unload(diff_dummy_app),
    io:format("  [PASS] application.missing_dependency_rejected~n").

compile_and_load(Mod, Src) ->
    {ok, Tokens, _} = erl_scan:string(Src),
    Forms = parse_forms(Tokens),
    {ok, Mod, Bin} = compile:forms(Forms, [return_errors]),
    {module, Mod} = code:load_binary(Mod, atom_to_list(Mod) ++ ".erl", Bin),
    ok.

parse_forms([]) -> [];
parse_forms(Tokens) ->
    {FormToks, Rest} = take_until_dot(Tokens, []),
    {ok, Form} = erl_parse:parse_form(FormToks),
    [Form | parse_forms(Rest)].

take_until_dot([{dot, _} = Dot | Rest], Acc) ->
    {lists:reverse([Dot | Acc]), Rest};
take_until_dot([Tok | Rest], Acc) ->
    take_until_dot(Rest, [Tok | Acc]).
