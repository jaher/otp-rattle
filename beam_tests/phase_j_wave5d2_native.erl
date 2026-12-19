-module(phase_j_wave5d2_native).
-export([
    test_supervisor_one_for_one_and_dynamic/0,
    test_supervisor_one_for_all_and_simple/0,
    test_supervisor_bridge/0,
    test_gen_statem_state_functions_enter_postpone_timers/0,
    test_gen_statem_handle_event_and_exports/0,
    %% Worker / supervisor / bridge / statem callbacks
    init/1,
    handle_call/3,
    handle_cast/2,
    terminate/2,
    start_worker/1,
    callback_mode/0,
    locked/3,
    unlocked/3,
    terminate/3
]).

start_worker(InitVal) ->
    gen_server:start_link(?MODULE, {worker, InitVal}, []).

%% ── Test 1: supervisor one_for_one + dynamic child ops + crash restart ─────
test_supervisor_one_for_one_and_dynamic() ->
    ChkOk = supervisor:check_childspecs([#{id => w1, start => {?MODULE, start_worker, [10]}}]),
    ChkBad = supervisor:check_childspecs([not_a_spec]),
    {ok, Sup} = supervisor:start_link(?MODULE, {sup_1for1}),
    CbMod = supervisor:get_callback_module(Sup),
    Cnt1 = supervisor:count_children(Sup),
    [{w1, P1, worker, [?MODULE]}] = supervisor:which_children(Sup),
    {ok, {w1, P1, worker, [?MODULE]}} = supervisor:which_child(Sup, w1),
    {ok, Spec1} = supervisor:get_childspec(Sup, w1),
    V1 = gen_server:call(P1, get),
    %% Dynamic start_child
    {ok, P2} = supervisor:start_child(Sup, #{id => w2, start => {?MODULE, start_worker, [20]}}),
    V2 = gen_server:call(P2, get),
    %% Kill w1 -> supervisor restarts it with a new Pid!
    MRef = erlang:monitor(process, P1),
    exit(P1, kill),
    receive {'DOWN', MRef, process, P1, killed} -> ok after 1000 -> error(no_down) end,
    P1New = wait_new_pid(Sup, w1, P1, 50),
    RestartedOk = (is_pid(P1New) andalso P1New =/= P1),
    V1New = gen_server:call(P1New, get),
    %% terminate_child -> restart_child -> terminate_child -> delete_child
    ok = supervisor:terminate_child(Sup, w2),
    {ok, P2New} = supervisor:restart_child(Sup, w2),
    Re2Ok = (is_pid(P2New) andalso P2New =/= P2),
    ok = supervisor:terminate_child(Sup, w2),
    ok = supervisor:delete_child(Sup, w2),
    NotFound = supervisor:which_child(Sup, w2),
    ok = supervisor:stop(Sup),
    {ChkOk, ChkBad, CbMod, Cnt1, maps:get(id, Spec1), V1, V2, RestartedOk, V1New, Re2Ok, NotFound}.

wait_new_pid(_Sup, _Id, _Old, 0) -> timeout;
wait_new_pid(Sup, Id, Old, N) ->
    case supervisor:which_child(Sup, Id) of
        {ok, {Id, P, _, _}} when is_pid(P), P =/= Old -> P;
        _ -> timer:sleep(10), wait_new_pid(Sup, Id, Old, N - 1)
    end.

%% ── Test 2: supervisor one_for_all + simple_one_for_one ────────────────────
test_supervisor_one_for_all_and_simple() ->
    {ok, SupA} = supervisor:start_link(?MODULE, {sup_1forall}),
    {ok, {a1, Pa1, _, _}} = supervisor:which_child(SupA, a1),
    {ok, {a2, Pa2, _, _}} = supervisor:which_child(SupA, a2),
    MRef = erlang:monitor(process, Pa1),
    exit(Pa1, kill),
    receive {'DOWN', MRef, process, Pa1, killed} -> ok after 1000 -> error(no_down) end,
    Pa1New = wait_new_pid(SupA, a1, Pa1, 50),
    Pa2New = wait_new_pid(SupA, a2, Pa2, 50),
    AllRestarted = (is_pid(Pa1New) andalso Pa1New =/= Pa1 andalso is_pid(Pa2New) andalso Pa2New =/= Pa2),
    ok = supervisor:stop(SupA),
    %% simple_one_for_one
    {ok, SupS} = supervisor:start_link(?MODULE, {sup_simple}),
    {ok, S1} = supervisor:start_child(SupS, [101]),
    {ok, S2} = supervisor:start_child(SupS, [202]),
    Vs = {gen_server:call(S1, get), gen_server:call(S2, get)},
    CntS = supervisor:count_children(SupS),
    ok = supervisor:terminate_child(SupS, S1),
    CntS2 = supervisor:count_children(SupS),
    ok = supervisor:stop(SupS),
    {AllRestarted, Vs, CntS, CntS2}.

%% ── Test 3: supervisor_bridge ──────────────────────────────────────────────
test_supervisor_bridge() ->
    Self = self(),
    {ok, Br} = supervisor_bridge:start_link(?MODULE, {bridge_init, Self}),
    Child = receive {bridge_child, P} -> P after 1000 -> error(no_child) end,
    Alive1 = is_process_alive(Br) andalso is_process_alive(Child),
    ok = gen_server:stop(Br),
    TermNotif = receive {bridge_terminated, normal} -> ok after 1000 -> timeout end,
    {Alive1, TermNotif}.

%% ── Test 4: gen_statem state_functions + state_enter + postpone + timers ───
test_gen_statem_state_functions_enter_postpone_timers() ->
    {ok, Sm} = gen_statem:start_link(?MODULE, {statem_init, []}, []),
    %% Request sent while `locked` is postponed!
    ReqPost = gen_statem:send_request(Sm, get_log),
    %% Unlock transitions locked -> unlocked, triggering enter AND replaying postponed get_log!
    ok = gen_statem:cast(Sm, unlock),
    {reply, Log1} = gen_statem:wait_response(ReqPost, 1000),
    %% Trigger {next_event, internal, step} + state_timeout
    ok = gen_statem:call(Sm, run_next_and_timer),
    timer:sleep(40),
    Log2 = gen_statem:call(Sm, get_log),
    {SysState, _SysData} = sys:get_state(Sm),
    ok = gen_statem:stop(Sm),
    {Log1, Log2, SysState}.

%% ── Test 5: exact exports & behaviour_info for all 3 Wave 5d-2 modules ─────
test_gen_statem_handle_event_and_exports() ->
    Mods = [supervisor, supervisor_bridge, gen_statem],
    Counts = [{M, length(M:module_info(exports))} || M <- Mods],
    Behs = {
        supervisor:behaviour_info(callbacks),
        supervisor_bridge:behaviour_info(callbacks),
        gen_statem:behaviour_info(callbacks),
        gen_statem:behaviour_info(optional_callbacks)
    },
    {Counts, Behs}.

%% ── Callbacks ──────────────────────────────────────────────────────────────
init({worker, Val}) ->
    {ok, Val};
init({sup_1for1}) ->
    {ok, {#{strategy => one_for_one, intensity => 5, period => 10}, [
        #{id => w1, start => {?MODULE, start_worker, [10]}}
    ]}};
init({sup_1forall}) ->
    {ok, {#{strategy => one_for_all, intensity => 5, period => 10}, [
        #{id => a1, start => {?MODULE, start_worker, [1]}},
        #{id => a2, start => {?MODULE, start_worker, [2]}}
    ]}};
init({sup_simple}) ->
    {ok, {#{strategy => simple_one_for_one, intensity => 5, period => 10}, [
        #{id => sw, start => {?MODULE, start_worker, []}, restart => transient}
    ]}};
init({bridge_init, Parent}) ->
    P = spawn_link(fun() -> receive stop -> ok end end),
    Parent ! {bridge_child, P},
    {ok, P, {Parent, P}};
init({statem_init, Log}) ->
    {ok, locked, Log}.

handle_call(get, _From, Val) ->
    {reply, Val, Val}.

handle_cast(_Msg, Val) ->
    {noreply, Val}.

terminate(Reason, {Parent, Child}) ->
    Child ! stop,
    Parent ! {bridge_terminated, Reason},
    ok;
terminate(_Reason, _Val) ->
    ok.

%% gen_statem callbacks
callback_mode() ->
    [state_functions, state_enter].

locked(enter, OldState, Log) ->
    {keep_state, Log ++ [{enter, locked, OldState}]};
locked(cast, unlock, Log) ->
    {next_state, unlocked, Log ++ [unlocked_ev]};
locked({call, _From}, get_log, _Log) ->
    {keep_state_and_data, [postpone]}.

unlocked(enter, OldState, Log) ->
    {keep_state, Log ++ [{enter, unlocked, OldState}]};
unlocked({call, From}, get_log, Log) ->
    {keep_state_and_data, [{reply, From, Log}]};
unlocked({call, From}, run_next_and_timer, Log) ->
    {keep_state, Log, [
        {reply, From, ok},
        {next_event, internal, did_internal},
        {state_timeout, 15, did_st_timeout}
    ]};
unlocked(internal, did_internal, Log) ->
    {keep_state, Log ++ [internal_ok]};
unlocked(state_timeout, did_st_timeout, Log) ->
    {keep_state, Log ++ [st_timeout_ok]}.

terminate(_Reason, _State, _Data) ->
    ok.
