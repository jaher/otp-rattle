-module(phase_j_wave5d1_native).
-export([
    test_proc_lib_and_gen_pure/0,
    test_gen_server_full/0,
    test_gen_event_full/0,
    test_gen_fsm_full/0,
    test_w5d1_exports_and_beh/0,
    %% Internal callback helpers
    pl_worker/1,
    init/1,
    handle_call/3,
    handle_cast/2,
    handle_info/2,
    handle_continue/2,
    terminate/2,
    code_change/3,
    %% gen_event callbacks
    handle_event/2,
    handle_call/2,
    %% gen_fsm callbacks
    locked/2,
    locked/3,
    unlocked/2,
    unlocked/3,
    handle_event/3,
    handle_sync_event/4,
    terminate/3
]).

%% ── Test 1: proc_lib + gen + sys pure helpers & start_link/start_monitor ───
test_proc_lib_and_gen_pure() ->
    %% proc_lib labels
    ok = proc_lib:set_label(my_test_lbl),
    Lbl = proc_lib:get_label(self()),
    %% proc_lib:start_link + init_ack + initial_call
    {ok, W1} = proc_lib:start_link(?MODULE, pl_worker, [self()]),
    Ic1 = proc_lib:initial_call(W1),
    W1 ! {ping, self()},
    R1 = receive {pong, W1} -> ok after 1000 -> timeout end,
    ok = proc_lib:stop(W1),
    %% proc_lib:start_monitor returns {AckRet, MRef}
    {{ok, W2}, MRef2} = proc_lib:start_monitor(?MODULE, pl_worker, [self()]),
    W2 ! stop_now,
    Down2 = receive {'DOWN', MRef2, process, W2, normal} -> down_ok after 1000 -> timeout end,
    %% gen pure helpers
    Names = {gen:name({local, foo}), gen:name({global, bar}), gen:name({via, m, baz})},
    Hib = {gen:hibernate_after([]), gen:hibernate_after([{hibernate_after, 250}])},
    Hdr = gen:format_status_header("Status for", demo),
    Dbg = {gen:debug_options(demo, [{debug, [trace]}]), sys:get_debug(trace, sys:debug_options([trace]), false), sys:get_log(sys:debug_options([{log, 4}]))},
    %% gen:send_request + reqids + wait_response + check_response
    Echo = spawn(fun() ->
        receive
            {'$gen_call', From, {echo, X}} -> gen:reply(From, {echoed, X})
        end
    end),
    C0 = gen:reqids_new(),
    Sz0 = gen:reqids_size(C0),
    C1 = gen:send_request(Echo, '$gen_call', {echo, 99}, lbl_echo, C0),
    Sz1 = gen:reqids_size(C1),
    {{reply, {echoed, 99}}, lbl_echo, C2} = gen:wait_response(C1, 1000, true),
    Sz2 = gen:reqids_size(C2),
    {Lbl, Ic1, R1, Down2, Names, Hib, Hdr, Dbg, {Sz0, Sz1, Sz2}}.

pl_worker(Parent) ->
    proc_lib:init_ack(Parent, {ok, self()}),
    pl_worker_loop(Parent).

pl_worker_loop(Parent) ->
    receive
        {ping, From} ->
            From ! {pong, self()},
            pl_worker_loop(Parent);
        stop_now ->
            ok;
        {system, From, {terminate, Reason}} ->
            gen:reply(From, ok),
            exit(Reason);
        {system, From, _} ->
            gen:reply(From, ok),
            pl_worker_loop(Parent)
    end.

%% ── Test 2: full gen_server lifecycle + nested call + sys + reqids ─────────
test_gen_server_full() ->
    %% ignore & stop from init
    Ign = gen_server:start_link(?MODULE, {gs_ignore}, []),
    Stp = gen_server:start(?MODULE, {gs_fail, bad_init}, []),
    %% Start two servers: B (inner) and A (outer with handle_continue & nested call to B!)
    {ok, B} = gen_server:start_link(?MODULE, {gs_init, 100, undefined}, []),
    {ok, A} = gen_server:start_link({local, w5d1_gs_a}, ?MODULE, {gs_init_cont, 10, B}, []),
    %% Duplicate local registration -> already_started
    Dup = case gen_server:start_link({local, w5d1_gs_a}, ?MODULE, {gs_init, 0, undefined}, []) of
        {error, {already_started, P}} when P =:= A -> already_ok;
        Other -> Other
    end,
    %% handle_continue bumped 10 -> 15
    V1 = gen_server:call(w5d1_gs_a, get),
    %% cast + call
    ok = gen_server:cast(w5d1_gs_a, {add, 5}),
    V2 = gen_server:call(w5d1_gs_a, get),
    %% deferred reply via gen_server:reply/2
    Def = gen_server:call(w5d1_gs_a, deferred_ping),
    %% nested gen_server:call(B, ...) from inside A's handle_call!
    Nest = gen_server:call(w5d1_gs_a, {nested_add, 23}),
    %% handle_info
    w5d1_gs_a ! {info_add, 7},
    V3 = gen_server:call(w5d1_gs_a, get),
    %% send_request + wait_response
    Req = gen_server:send_request(w5d1_gs_a, get),
    {reply, V4} = gen_server:wait_response(Req, 1000),
    %% multi_call on local node
    {[{NodeRep, V5}], []} = gen_server:multi_call([node()], w5d1_gs_a, get, 1000),
    NodeOk = (NodeRep =:= node()),
    %% sys:get_state, replace_state, suspend, resume
    StBefore = sys:get_state(w5d1_gs_a),
    StAfter = sys:replace_state(w5d1_gs_a, fun({gs, Val, Peer}) -> {gs, Val + 1000, Peer} end),
    ok = sys:suspend(w5d1_gs_a),
    ok = sys:resume(w5d1_gs_a),
    V6 = gen_server:call(w5d1_gs_a, get),
    %% stop cleanly
    ok = gen_server:stop(w5d1_gs_a),
    ok = gen_server:stop(B),
    {Ign, Stp, Dup, V1, V2, Def, Nest, V3, V4, V5, NodeOk, element(2, StBefore), element(2, StAfter), V6}.

%% ── Test 3: full gen_event lifecycle ───────────────────────────────────────
test_gen_event_full() ->
    {ok, Ev} = gen_event:start_link(),
    W0 = gen_event:which_handlers(Ev),
    ok = gen_event:add_handler(Ev, {?MODULE, h1}, {ev_init, []}),
    W1 = gen_event:which_handlers(Ev),
    ok = gen_event:notify(Ev, e1),
    ok = gen_event:sync_notify(Ev, e2),
    Log1 = gen_event:call(Ev, {?MODULE, h1}, get_log),
    Req = gen_event:send_request(Ev, {?MODULE, h1}, get_log),
    {reply, Log2} = gen_event:wait_response(Req, 1000),
    ok = gen_event:swap_handler(Ev, {{?MODULE, h1}, swap_out}, {{?MODULE, h2}, swap_in}),
    W2 = gen_event:which_handlers(Ev),
    Swapped = gen_event:call(Ev, {?MODULE, h2}, get_log),
    DelRes = gen_event:delete_handler(Ev, {?MODULE, h2}, bye),
    W3 = gen_event:which_handlers(Ev),
    ok = gen_event:stop(Ev),
    {W0, W1, Log1, Log2, W2, Swapped, DelRes, W3}.

%% ── Test 4: full gen_fsm lifecycle ─────────────────────────────────────────
test_gen_fsm_full() ->
    {ok, Fsm} = gen_fsm:start_link(?MODULE, {fsm_init, 0}, []),
    S0 = gen_fsm:sync_send_all_state_event(Fsm, where),
    ok = gen_fsm:send_event(Fsm, unlock),
    S1 = gen_fsm:sync_send_all_state_event(Fsm, where),
    R1 = gen_fsm:sync_send_event(Fsm, {inc, 7}),
    ok = gen_fsm:send_all_state_event(Fsm, {bump, 3}),
    S2 = gen_fsm:sync_send_all_state_event(Fsm, where),
    ok = gen_fsm:send_event(Fsm, lock),
    S3 = gen_fsm:sync_send_all_state_event(Fsm, where),
    {SysStateName, SysData} = sys:get_state(Fsm),
    ok = gen_fsm:stop(Fsm),
    {S0, S1, R1, S2, S3, SysStateName, SysData}.

%% ── Test 5: exact behaviour_info & export counts across all 6 modules ──────
test_w5d1_exports_and_beh() ->
    Mods = [proc_lib, sys, gen, gen_server, gen_event, gen_fsm],
    Counts = [{M, length(M:module_info(exports))} || M <- Mods],
    Behs = {
        sys:behaviour_info(callbacks),
        gen_server:behaviour_info(callbacks),
        gen_server:behaviour_info(optional_callbacks),
        gen_event:behaviour_info(callbacks),
        gen_fsm:behaviour_info(callbacks)
    },
    {Counts, Behs}.

%% ── Callbacks (gen_server / gen_event / gen_fsm) ───────────────────────────
init({gs_ignore}) ->
    ignore;
init({gs_fail, R}) ->
    {stop, R};
init({gs_init, N, Peer}) ->
    {ok, {gs, N, Peer}};
init({gs_init_cont, N, Peer}) ->
    {ok, {gs, N, Peer}, {continue, bump5}};
init({ev_init, L}) ->
    {ok, L};
init({swap_in, Prev}) ->
    {ok, {swapped, Prev}};
init({fsm_init, N}) ->
    {ok, locked, N}.

handle_continue(bump5, {gs, N, Peer}) ->
    {noreply, {gs, N + 5, Peer}}.

handle_call(get, _From, {gs, N, _Peer} = S) ->
    {reply, N, S};
handle_call(deferred_ping, From, S) ->
    spawn(fun() -> gen_server:reply(From, deferred_pong) end),
    {noreply, S};
handle_call({nested_add, K}, _From, {gs, N, Peer} = S) ->
    ok = gen_server:cast(Peer, {add, K}),
    PeerVal = gen_server:call(Peer, get),
    {reply, {N, PeerVal}, S}.

handle_cast({add, K}, {gs, N, Peer}) ->
    {noreply, {gs, N + K, Peer}}.

handle_info({info_add, K}, {gs, N, Peer}) ->
    {noreply, {gs, N + K, Peer}}.

terminate(swap_out, State) ->
    {terminated_with, State};
terminate(bye, State) ->
    {bye_state, State};
terminate(_Reason, _State) ->
    ok.

code_change(_OldVsn, State, _Extra) ->
    {ok, State}.

%% gen_event callbacks
handle_event(Ev, State) ->
    {ok, State ++ [Ev]}.

handle_call(get_log, State) ->
    {ok, State, State}.

%% gen_fsm callbacks
locked(unlock, Data) ->
    {next_state, unlocked, Data}.

locked(_Ev, _From, Data) ->
    {reply, locked_err, locked, Data}.

unlocked(lock, Data) ->
    {next_state, locked, Data}.

unlocked({inc, K}, _From, Data) ->
    {reply, Data + K, unlocked, Data + K}.

handle_event({bump, K}, StateName, Data) ->
    {next_state, StateName, Data + K}.

handle_sync_event(where, _From, StateName, Data) ->
    {reply, {StateName, Data}, StateName, Data}.

terminate(_Reason, _StateName, _Data) ->
    ok.
