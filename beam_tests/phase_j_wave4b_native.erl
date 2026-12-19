-module(phase_j_wave4b_native).
-export([
    test_sups_and_kernel/0,
    test_logger_handlers/0,
    test_shell_docs_markdown/0,
    test_edlin_helpers/0,
    test_inet_and_global/0,
    test_raw_file_io/0
]).

test_sups_and_kernel() ->
    DetsInit = dets_sup:init([]),
    DLogInit = disk_log_sup:init([]),
    KCInit = kernel_config:init([]),
    {ok, KCState} = KCInit,
    {noreply, KCState} = kernel_config:handle_info(ignored, KCState),
    {ok, KCState} = kernel_config:code_change(old, KCState, []),
    ok = kernel_config:terminate(normal, KCState),
    ok = kernel:stop(ignored),
    ok = kernel:config_change([], [], []),
    DistInit = erl_distribution:init([demo_node]),
    AppStartEmpty = application_starter:start([], normal, []),
    {
        DetsInit, DLogInit, KCInit, DistInit, AppStartEmpty,
        {
            length(dets_sup:module_info(exports)),
            length(disk_log_sup:module_info(exports)),
            length(kernel:module_info(exports)),
            length(kernel_config:module_info(exports)),
            length(erl_distribution:module_info(exports)),
            length(application_starter:module_info(exports))
        }
    }.

test_logger_handlers() ->
    HWInit = logger_handler_watcher:init([]),
    {ok, HWSt} = HWInit,
    {noreply, HWSt} = logger_handler_watcher:handle_cast(x, HWSt),
    ok = logger_handler_watcher:terminate(normal, HWSt),
    %% error_logger_file_h
    LogF = "/tmp/w4b_el_file_h.log",
    {ok, FSt} = error_logger_file_h:init(LogF),
    {ok, LogF, FSt} = error_logger_file_h:handle_call(filename, FSt),
    {ok, FSt} = error_logger_file_h:handle_info(ignored, FSt),
    _ = error_logger_file_h:terminate(normal, FSt),
    _ = file:delete(LogF),
    %% error_logger_tty_h
    {ok, TSt} = error_logger_tty_h:init([]),
    {ok, TSt} = error_logger_tty_h:handle_info(ignored, TSt),
    _ = error_logger_tty_h:terminate(normal, TSt),
    %% log_mf_h
    {Dir, MaxB, MaxF, Pred} = log_mf_h:init("/tmp/w4b_lmf", 1024, 3),
    PredOk = Pred(any_event),
    %% logger_backend:log_allowed/3 with a simple handler registered in logger_config
    Tid = logger_config:new(w4b_lb_tab),
    true = logger_config:create(Tid, sh, #{id => sh, module => logger_simple_h, level => all, filters => [], filter_default => log, config => #{}}),
    ok = logger_backend:log_allowed(#{level => info, msg => {string, "hi"}, meta => #{}}, Tid, #{handlers => [sh], filters => [], filter_default => log}),
    true = ets:delete(Tid),
    {
        HWInit, {Dir, MaxB, MaxF, PredOk},
        {
            length(logger_backend:module_info(exports)),
            length(logger_handler_watcher:module_info(exports)),
            length(error_logger_file_h:module_info(exports)),
            length(error_logger_tty_h:module_info(exports)),
            length(log_mf_h:module_info(exports))
        }
    }.

test_shell_docs_markdown() ->
    Md1 = <<"# Heading\n\nHello *world* and `code`.\n\n## Sub\n\n- item1\n- item2\n">>,
    Ast1 = shell_docs_markdown:parse_md(Md1),
    {Ast1, length(shell_docs_markdown:module_info(exports))}.

test_edlin_helpers() ->
    KM = edlin_key:get_key_map(),
    Modes = lists:sort(maps:keys(KM)),
    UpAction = maps:get("\e[A", maps:get(normal, KM)),
    Esc = edlin_key:get_valid_escape_key("A", "\e[A"),
    Ctx1 = edlin_context:get_context(lists:reverse("lists:map(")),
    Odd1 = edlin_context:odd_quotes($", "ab\"cd"),
    Odd2 = edlin_context:odd_quotes($", "ab\"cd\"ef"),
    Arity = edlin_type_suggestion:get_arity([], {type, 0, "fun", [{type, 0, product, [a, b]}, c]}, []),
    GHLoad = is_list(group_history:load()),
    {
        Modes, UpAction, Esc, Ctx1, Odd1, Odd2, Arity, GHLoad,
        {
            length(edlin_key:module_info(exports)),
            length(edlin_context:module_info(exports)),
            length(edlin_type_suggestion:module_info(exports)),
            length(group_history:module_info(exports))
        }
    }.

test_inet_and_global() ->
    {ok, {hostent, "localhost", _, inet, 4, [{127, 0, 0, 1}]}} = inet_hosts:gethostbyname("localhost"),
    {ok, {hostent, "localhost", _, inet, 4, [{127, 0, 0, 1}]}} = inet_hosts:gethostbyaddr({127, 0, 0, 1}),
    {
        inet_hosts_ok,
        {
            length(inet_config:module_info(exports)),
            length(inet_hosts:module_info(exports)),
            length(global_search:module_info(exports))
        }
    }.

test_raw_file_io() ->
    P = "/tmp/w4b_raw_io.txt",
    ok = file:write_file(P, <<"raw-io-ok">>),
    {ok, Fd} = raw_file_io:open(P, [read, binary]),
    {ok, Data} = file:read(Fd, 64),
    ok = file:close(Fd),
    _ = file:delete(P),
    {Data, length(raw_file_io:module_info(exports))}.
