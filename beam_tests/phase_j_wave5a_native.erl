-module(phase_j_wave5a_native).
-export([
    start/2,
    start_phase/3,
    stop/1,
    test_application_lifecycle/0,
    test_application_controller_and_master/0,
    test_disk_log_halt_and_external/0,
    test_disk_log_wrap_and_disk_log_1/0,
    test_data_publisher/0
]).

%% Application callbacks for w5a_demo
start(_StartType, StartArgs) ->
    persistent_term:put(w5a_started, StartArgs),
    Pid = spawn_link(fun() -> receive stop -> ok end end),
    {ok, Pid, {state, StartArgs}}.

start_phase(Phase, _StartType, PhaseArgs) ->
    persistent_term:put(w5a_phase, {Phase, PhaseArgs}),
    ok.

stop(State) ->
    persistent_term:put(w5a_stopped, State),
    ok.

%% 1. `application` (39/39) full lifecycle
test_application_lifecycle() ->
    _ = try logger:set_handler_config(default, level, none) catch _:_ -> ok end,
    CB = application:behaviour_info(callbacks),
    OCB = application:behaviour_info(optional_callbacks),
    Spec = {application, w5a_demo, [
        {description, "Wave 5a demo"},
        {vsn, "1.0.0"},
        {modules, [phase_j_wave5a_native]},
        {registered, []},
        {applications, []},
        {mod, {phase_j_wave5a_native, [hello_arg]}},
        {start_phases, [{phase1, p1_arg}]},
        {env, [{k1, v1}, {k2, 42}]}
    ]},
    ok = application:load(Spec),
    Loaded1 = lists:member({w5a_demo, "Wave 5a demo", "1.0.0"}, application:loaded_applications()),
    {ok, Vsn} = application:get_key(w5a_demo, vsn),
    {ok, Desc} = application:get_key(w5a_demo, description),
    {ok, E1} = application:get_env(w5a_demo, k1),
    EDef = application:get_env(w5a_demo, missing_key, def_val),
    ok = application:set_env(w5a_demo, k3, 99),
    {ok, E3} = application:get_env(w5a_demo, k3),
    ok = application:unset_env(w5a_demo, k2),
    AllEnv = lists:sort(application:get_all_env(w5a_demo)),
    {ok, StartedApps} = application:ensure_all_started(w5a_demo),
    Running1 = lists:member({w5a_demo, "Wave 5a demo", "1.0.0"}, application:which_applications()),
    StartedMark = persistent_term:get(w5a_started),
    PhaseMark = persistent_term:get(w5a_phase),
    {ok, AppByMod} = application:get_application(phase_j_wave5a_native),
    ok = application:stop(w5a_demo),
    StoppedMark = persistent_term:get(w5a_stopped),
    Running2 = lists:member({w5a_demo, "Wave 5a demo", "1.0.0"}, application:which_applications()),
    ok = application:unload(w5a_demo),
    Loaded2 = lists:member({w5a_demo, "Wave 5a demo", "1.0.0"}, application:loaded_applications()),
    persistent_term:erase(w5a_started),
    persistent_term:erase(w5a_phase),
    persistent_term:erase(w5a_stopped),
    {
        CB, OCB, Loaded1, Vsn, Desc, E1, EDef, E3, AllEnv,
        StartedApps, Running1, StartedMark, PhaseMark, AppByMod,
        StoppedMark, Running2, Loaded2,
        length(application:module_info(exports)),
        length(application_controller:module_info(exports)),
        length(application_master:module_info(exports))
    }.

%% 2. `application_controller` (46/46) & `application_master` (6/6)
test_application_controller_and_master() ->
    {Chg, New, Rem} = application_controller:do_config_diff(
        [{a, 10}, {c, 3}],
        [{a, 1}, {b, 2}]
    ),
    Spec = {application, w5a_ctrl_app, [
        {description, "Ctrl test"},
        {vsn, "0.1"},
        {modules, []},
        {registered, []},
        {applications, []},
        {env, [{x, 7}]}
    ]},
    ok = application_controller:load_application(Spec),
    {ok, X1} = application_controller:get_env(w5a_ctrl_app, x),
    ok = application_controller:set_env(w5a_ctrl_app, y, 8),
    {ok, Y1} = application_controller:get_env(w5a_ctrl_app, y),
    ok = application_controller:unset_env(w5a_ctrl_app, x),
    X2 = application_controller:get_env(w5a_ctrl_app, x),
    ok = application_controller:unload_application(w5a_ctrl_app),
    {lists:sort(Chg), lists:sort(New), lists:sort(Rem), X1, Y1, X2}.

%% 3. `disk_log` (48/48) halt internal + external + `disk_log_server` (12/12)
test_disk_log_halt_and_external() ->
    P1 = "/tmp/w5a_halt_int.dlog",
    P2 = "/tmp/w5a_halt_ext.dlog",
    _ = file:delete(P1),
    _ = file:delete(P2),
    {ok, w5a_halt} = disk_log:open([
        {name, w5a_halt},
        {file, P1},
        {type, halt},
        {format, internal}
    ]),
    ok = disk_log:log(w5a_halt, {item, 1, <<"alpha">>}),
    ok = disk_log:log_terms(w5a_halt, [{item, 2}, [a, b, c]]),
    ok = disk_log:sync(w5a_halt),
    Info = disk_log:info(w5a_halt),
    InfoName = proplists:get_value(name, Info),
    InfoType = proplists:get_value(type, Info),
    InfoFmt = proplists:get_value(format, Info),
    InfoStatus = proplists:get_value(status, Info),
    AllLogs = disk_log:all(),
    InAcc = lists:member(w5a_halt, AllLogs),
    {C1, Terms1} = disk_log:chunk(w5a_halt, start),
    End1 = disk_log:chunk(w5a_halt, C1),
    ok = disk_log:truncate(w5a_halt),
    EndAfterTrunc = disk_log:chunk(w5a_halt, start),
    ok = disk_log:close(w5a_halt),
    %% External format
    {ok, w5a_ext} = disk_log:open([
        {name, w5a_ext},
        {file, P2},
        {type, halt},
        {format, external}
    ]),
    ok = disk_log:blog(w5a_ext, <<"line1\n">>),
    ok = disk_log:blog_terms(w5a_ext, [<<"line2\n">>, <<"line3\n">>]),
    ok = disk_log:close(w5a_ext),
    {ok, ExtBytes} = file:read_file(P2),
    _ = file:delete(P1),
    _ = file:delete(P2),
    {
        InfoName, InfoType, InfoFmt, InfoStatus, InAcc,
        Terms1, End1, EndAfterTrunc, ExtBytes,
        is_list(disk_log:format_error({name_already_open, foo}))
    }.

%% 4. `disk_log` wrap + `wrap_log_reader` cross-check + `disk_log_1` (44/44)
test_disk_log_wrap_and_disk_log_1() ->
    Base = "/tmp/w5a_wrap_test",
    cleanup_wrap(Base),
    {ok, w5a_wrap} = disk_log:open([
        {name, w5a_wrap},
        {file, Base},
        {type, wrap},
        {format, internal},
        {size, {200, 3}}
    ]),
    ok = disk_log:log(w5a_wrap, {w, 1}),
    ok = disk_log:log(w5a_wrap, {w, 2}),
    ok = disk_log:next_file(w5a_wrap),
    ok = disk_log:log(w5a_wrap, {w, 3}),
    ok = disk_log:sync(w5a_wrap),
    ok = disk_log:close(w5a_wrap),
    %% Verify wire format via wrap_log_reader & disk_log_1!
    Sz = disk_log_1:read_size_file(Base),
    SzV = disk_log_1:read_size_file_version(Base),
    {ok, R1} = wrap_log_reader:open(Base, 1),
    {R1b, W1Terms} = wrap_log_reader:chunk(R1),
    {_R1c, eof} = wrap_log_reader:chunk(R1b),
    ok = wrap_log_reader:close(R1b),
    {ok, R2} = wrap_log_reader:open(Base, 2),
    {R2b, W2Terms} = wrap_log_reader:chunk(R2),
    ok = wrap_log_reader:close(R2b),
    H1 = disk_log_1:is_head(<<1, 2, 3, 4, 99, 88, 77, 11>>),
    H2 = disk_log_1:is_head(<<1, 2, 3, 4, 99, 88, 77, 22>>),
    H3 = disk_log_1:is_head(<<0, 0, 0, 0, 0, 0, 0, 0>>),
    cleanup_wrap(Base),
    {
        Sz, SzV, W1Terms, W2Terms, H1, H2, H3,
        length(disk_log:module_info(exports)),
        length(disk_log_1:module_info(exports)),
        length(disk_log_server:module_info(exports))
    }.

cleanup_wrap(Base) ->
    _ = file:delete(Base ++ ".1"),
    _ = file:delete(Base ++ ".2"),
    _ = file:delete(Base ++ ".3"),
    _ = file:delete(Base ++ ".idx"),
    _ = file:delete(Base ++ ".siz"),
    ok.

%% 5. `data_publisher` (13/13)
test_data_publisher() ->
    CB = data_publisher:behaviour_info(callbacks),
    OCB = data_publisher:behaviour_info(optional_callbacks),
    {CB, OCB, length(data_publisher:module_info(exports))}.
