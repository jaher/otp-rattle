-module(phase_j_wave4c_native).
-export([
    test_logger_handler/0,
    test_logger_proxy_and_olp/0,
    test_logger_handlers_common_std_disk/0,
    test_logger_server/0,
    test_logger_full_pipeline/0,
    test_error_logger/0,
    %% Custom logger handler callbacks for live end-to-end pipeline test
    adding_handler/1,
    removing_handler/1,
    log/2
]).

%% Custom handler callbacks used by test_logger_full_pipeline/0
adding_handler(Config) ->
    {ok, Config}.

removing_handler(_Config) ->
    ok.

log(LogEvent, #{config := #{target := Target}}) ->
    Target ! {captured_log, maps:get(level, LogEvent), maps:get(msg, LogEvent), maps:get(tag, maps:get(meta, LogEvent), none)},
    ok;
log(_LogEvent, _Config) ->
    ok.

%% 1. `logger_handler` (1/1 — UNBLOCKED!)
test_logger_handler() ->
    CBs = lists:sort(logger_handler:behaviour_info(callbacks)),
    Opt = lists:sort(logger_handler:behaviour_info(optional_callbacks)),
    Undef = try logger_handler:behaviour_info(unknown) catch error:function_clause -> fc end,
    {CBs, Opt, Undef, length(logger_handler:module_info(exports))}.

%% 2. `logger_proxy` (10/10) + `logger_olp` (20/20)
test_logger_proxy_and_olp() ->
    PrxDef = logger_proxy:get_default_config(),
    CS = logger_proxy:child_spec(),
    OlpDef = logger_olp:get_default_opts(),
    OlpRef0 = logger_olp:get_ref(),
    Self = self(),
    GotPid = logger_olp:get_pid({demo_olp, Self, my_ref}),
    {
        maps:get(burst_limit_enable, PrxDef),
        maps:get(sync_mode_qlen, PrxDef),
        maps:get(drop_mode_qlen, PrxDef),
        maps:get(flush_qlen, PrxDef),
        CS,
        maps:get(burst_limit_enable, OlpDef),
        maps:get(sync_mode_qlen, OlpDef),
        maps:get(drop_mode_qlen, OlpDef),
        maps:get(flush_qlen, OlpDef),
        OlpRef0,
        GotPid =:= Self,
        length(logger_proxy:module_info(exports)),
        length(logger_olp:module_info(exports))
    }.

%% 3. `logger_h_common` (16/16), `logger_std_h` (14/14), `logger_disk_log_h` (13/13)
test_logger_handlers_common_std_disk() ->
    FHC = logger_h_common:filter_config(#{id => hc, config => #{olp => fake, foo => 1}}),
    FStd = logger_std_h:filter_config(#{id => h1, config => #{type => standard_io, olp => fake, filesync_repeat_interval => no_repeat}}),
    FDisk = logger_disk_log_h:filter_config(#{id => h2, config => #{file => "a", olp => fake}}),
    {
        FHC,
        FStd,
        FDisk,
        length(logger_h_common:module_info(exports)),
        length(logger_std_h:module_info(exports)),
        length(logger_disk_log_h:module_info(exports))
    }.

%% 4. `logger_server` (20/20)
test_logger_server() ->
    Diff = logger_server:diff_maps(#{a => 1, b => 2}, #{a => 1, b => 3}),
    {Diff, length(logger_server:module_info(exports))}.

%% 5. `logger` (77/77 — PROMOTED PARTIAL -> FULL!)
test_logger_full_pipeline() ->
    Cmp = [
        logger:compare_levels(debug, info),
        logger:compare_levels(info, info),
        logger:compare_levels(error, info),
        logger:compare_levels(all, debug),
        logger:compare_levels(none, emergency)
    ],
    TS = logger:timestamp(),
    DefMeta = logger:add_default_metadata(#{custom => 1}),
    FST1 = logger:filter_stacktrace(foo, [{bar, a, 1, []}, {foo, b, 2, []}, {baz, c, 0, []}]),
    FST2 = logger:filter_stacktrace(foo, [{bar, a, 1, []}, {baz, c, 0, []}]),
    FR1 = logger:format_report(#{only_key => 99}),
    FR2 = logger:format_report([{a, 1}, {b, 2}]),
    FR3 = logger:format_report("hello"),
    FR4 = logger:format_report([]),
    FR5 = logger:format_report({hello, 42}),
    FOTP = logger:format_otp_report(#{label => {demo, test}, report => [{k, v}]}),
    %% Process metadata lifecycle
    PM0 = logger:get_process_metadata(),
    ok = logger:set_process_metadata(#{tag => pmeta_ok}),
    PM1 = logger:get_process_metadata(),
    ok = logger:update_process_metadata(#{extra => 7}),
    PM2 = logger:get_process_metadata(),
    %% Config inspection
    PCfg = logger:get_primary_config(),
    CfgKeys = lists:sort(maps:keys(logger:get_config())),
    PrxCfg = logger:get_proxy_config(),
    %% Live custom handler + filter + log dispatch (silence default stdout handler so harness stdout stays clean)
    ok = logger:set_handler_config(default, level, none),
    Self = self(),
    ok = logger:add_handler(w4c_cap, ?MODULE, #{level => info, config => #{target => Self}}),
    HasCap = lists:member(w4c_cap, logger:get_handler_ids()),
    ok = logger:set_module_level(?MODULE, info),
    AllowInfo = logger:allow(info, ?MODULE),
    AllowDebug = logger:allow(debug, ?MODULE),
    ok = logger:notice("hi_w4c"),
    Got1 = receive {captured_log, L1, M1, T1} -> {L1, M1, T1} after 500 -> timeout end,
    %% Add handler filter that stops messages containing debug/warning
    ok = logger:add_handler_filter(w4c_cap, stop_warn, {fun(#{level := warning}, _) -> stop; (_, _) -> ignore end, ok}),
    ok = logger:warning("should_be_stopped"),
    ok = logger:error("err_passes"),
    Got2 = receive {captured_log, L2, M2, T2} -> {L2, M2, T2} after 500 -> timeout end,
    ok = logger:remove_handler_filter(w4c_cap, stop_warn),
    ok = logger:remove_handler(w4c_cap),
    ok = logger:set_handler_config(default, level, all),
    HasCapAfter = lists:member(w4c_cap, logger:get_handler_ids()),
    ok = logger:unset_module_level(?MODULE),
    ok = logger:unset_process_metadata(),
    PM3 = logger:get_process_metadata(),
    {
        Cmp,
        is_integer(TS) andalso TS > 0,
        maps:is_key(pid, DefMeta) andalso maps:is_key(gl, DefMeta) andalso maps:is_key(time, DefMeta) andalso maps:get(custom, DefMeta) =:= 1,
        FST1, FST2,
        FR1, FR2, FR3, FR4, FR5, FOTP,
        PM0, PM1, PM2, PM3,
        maps:get(level, PCfg),
        CfgKeys,
        maps:get(sync_mode_qlen, PrxCfg),
        HasCap, HasCapAfter,
        AllowInfo, AllowDebug,
        Got1, Got2,
        length(logger:module_info(exports))
    }.

%% 6. `error_logger` (29/29 — PROMOTED PARTIAL -> FULL!)
test_error_logger() ->
    WM = error_logger:warning_map(),
    FD = error_logger:get_format_depth(),
    LT = error_logger:limit_term({a, [1, 2, 3]}),
    LF0 = error_logger:logfile(filename),
    ok = error_logger:tty(false),
    WH0 = error_logger:which_report_handlers(),
    {
        WM, FD, LT, LF0,
        is_list(WH0),
        length(error_logger:module_info(exports))
    }.
