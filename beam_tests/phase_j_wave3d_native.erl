-module(phase_j_wave3d_native).
-export([
    test_io_ansi/0,
    test_records/0,
    test_erl_features/0,
    test_otp_internal/0,
    test_logger_filters/0,
    test_prim_tty_sighandler/0,
    test_auth/0,
    test_kernel_refc/0
]).

test_io_ansi() ->
    %% 0-arity colors, styles, cursor, screen, tabs, hyperlinks
    R1 = {
        io_ansi:black(), io_ansi:red(), io_ansi:green(), io_ansi:yellow(),
        io_ansi:blue(), io_ansi:magenta(), io_ansi:cyan(), io_ansi:white(),
        io_ansi:default_color(),
        io_ansi:black_background(), io_ansi:blue_background(), io_ansi:default_background(),
        io_ansi:light_red(), io_ansi:light_green_background(),
        io_ansi:red_underline(), io_ansi:light_cyan_underline(), io_ansi:default_underline_color()
    },
    R2 = {
        io_ansi:bold(), io_ansi:bold_off(), io_ansi:dim(), io_ansi:dim_off(),
        io_ansi:italic(), io_ansi:italic_off(), io_ansi:underline(), io_ansi:underline_off(),
        io_ansi:double_underline(), io_ansi:curly_underline(),
        io_ansi:dotted_underline(), io_ansi:dashed_underline(),
        io_ansi:blink(), io_ansi:blink_off(), io_ansi:inverse(), io_ansi:inverse_off(),
        io_ansi:invisible(), io_ansi:invisible_off(),
        io_ansi:strikethrough(), io_ansi:strikethrough_off(),
        io_ansi:overline(), io_ansi:overline_off(), io_ansi:reset()
    },
    R3 = {
        io_ansi:clear(), io_ansi:erase_display(), io_ansi:erase_line(),
        io_ansi:delete_character(), io_ansi:insert_line(), io_ansi:delete_line(),
        io_ansi:alternate_character_set_mode(), io_ansi:alternate_character_set_mode_off(),
        io_ansi:cursor_up(), io_ansi:cursor_down(), io_ansi:cursor_forward(), io_ansi:cursor_backward(),
        io_ansi:cursor_home(), io_ansi:reverse_index(), io_ansi:cursor_save(), io_ansi:cursor_restore(),
        io_ansi:cursor_show(), io_ansi:cursor_hide(),
        io_ansi:cursor_next_line(), io_ansi:cursor_previous_line(), io_ansi:cursor_report_position(),
        io_ansi:alternate_screen(), io_ansi:alternate_screen_off(),
        io_ansi:scroll_forward(), io_ansi:scroll_backward(),
        io_ansi:tab(), io_ansi:tab_backward(), io_ansi:tab_set(),
        io_ansi:tab_clear(), io_ansi:tab_clear_all(),
        io_ansi:keypad_transmit_mode(), io_ansi:keypad_transmit_mode_off(),
        io_ansi:device_report_attributes(), io_ansi:hyperlink_reset()
    },
    %% Parameterized VTS functions
    R4 = {
        io_ansi:color_name_to_index(black), io_ansi:color_name_to_index(light_white),
        io_ansi:color(4), io_ansi:color(196), io_ansi:color(10, 20, 30),
        io_ansi:background(4), io_ansi:background(196), io_ansi:background(10, 20, 30),
        io_ansi:underline_color(5), io_ansi:underline_color(1, 2, 3),
        io_ansi:modify_color(1, 255, 128, 0),
        io_ansi:cursor(2, 3), io_ansi:cursor_move(2, -3), io_ansi:cursor_move(-1, 4), io_ansi:cursor_move(0, 0),
        io_ansi:cursor_up(3), io_ansi:cursor_down(3), io_ansi:cursor_forward(3), io_ansi:cursor_backward(3),
        io_ansi:cursor_horizontal_absolute(5), io_ansi:cursor_vertical_absolute(5),
        io_ansi:cursor_horizontal_vertical(5, 10),
        io_ansi:scroll_forward(3), io_ansi:scroll_backward(3), io_ansi:scroll_change_region(2, 20),
        io_ansi:insert_character(3), io_ansi:delete_character(2), io_ansi:erase_character(4),
        io_ansi:insert_line(2), io_ansi:delete_line(3),
        io_ansi:hyperlink_start("https://example.com"),
        io_ansi:hyperlink_start("https://example.com", [{"id", "42"}])
    },
    %% format, render, scan, enabled
    R5 = {
        io_ansi:enabled(),
        io_ansi:format([blue, "hi ~p"], [123], [{enabled, true}]),
        io_ansi:format([blue, "hi ~p"], [123], [{enabled, false}]),
        io_ansi:format([blue, bold, "ok"], [], [{enabled, true}, {color, false}, {reset, false}]),
        io_ansi:render([bold, "hello"], [{enabled, true}, {reset, false}]),
        io_ansi:render([bold, "hello"], [{enabled, false}]),
        io_ansi:scan(<<"\e[1mtext\e[0m">>),
        io_ansi:scan(<<"\e[34mblue\e[99;1H">>),
        length(io_ansi:module_info(exports))
    },
    {R1, R2, R3, R4, R5}.

test_records() ->
    Rec = records:create(my_mod, point, [{x, 10}, {y, 20}], #{is_exported => true}),
    Rec2 = records:update(Rec, my_mod, point, #{y => 99}),
    DupErr = try records:create(my_mod, bad, [{x, 1}, {x, 2}], #{is_exported => false}) of
        _ -> unexpected
    catch error:badarg -> badarg end,
    DefErr = try records:get_definition(nonexistent_mod_xyz, foo) of
        _ -> unexpected
    catch error:badarg -> badarg end,
    {
        records:get_module(Rec),
        records:get_name(Rec),
        records:is_exported(Rec),
        records:get_field_names(Rec),
        records:get(x, Rec),
        records:get(y, Rec),
        records:get(x, Rec2),
        records:get(y, Rec2),
        DupErr,
        DefErr,
        length(records:module_info(exports))
    }.

test_erl_features() ->
    BaseKw = fun(W) -> W =:= 'case' end,
    {ok, {Ftrs1, Kw1}} = erl_features:init_parse_state([], BaseKw),
    {ok, {Ftrs2, Kw2}} = erl_features:init_parse_state([{feature, maybe_expr, disable}], BaseKw),
    {ok, {Ftrs3, Kw3}} = erl_features:update_parse_state(enable, maybe_expr, Ftrs2, Kw2),
    {ok, {Ftrs4, Kw4}} = erl_features:keyword_fun(disable, maybe_expr, Ftrs3, Kw3),
    BadOpt = erl_features:init_parse_state([{feature, no_such_ftr, enable}], BaseKw),
    BadUpd = erl_features:update_parse_state(enable, no_such_ftr, [], BaseKw),
    InfoErr = try erl_features:info(no_such_ftr) of
        _ -> unexpected
    catch error:invalid_feature -> invalid_feature end,
    InfoMaybe = erl_features:info(maybe_expr),
    {
        erl_features:all(),
        erl_features:configurable(),
        erl_features:enabled(),
        erl_features:keywords() =:= ['maybe', 'else'],
        [atom_to_list(K) || K <- erl_features:keywords()],
        erl_features:keywords(maybe_expr) =:= ['maybe', 'else'],
        erl_features:keywords(compr_assign),
        maps:get(keywords, InfoMaybe) =:= ['maybe', 'else'],
        maps:remove(keywords, InfoMaybe),
        erl_features:info(compr_assign),
        lists:flatten(erl_features:short(maybe_expr)),
        lists:flatten(erl_features:long(maybe_expr)),
        lists:flatten(erl_features:format_error({invalid_features, [foo]})),
        lists:flatten(erl_features:format_error({invalid_features, [foo, bar]})),
        lists:flatten(erl_features:format_error({not_configurable, [a, b, c]})),
        erl_features:used(nonexistent_mod_xyz),
        erl_features:used("/nonexistent/path/x.beam"),
        {Ftrs1, Kw1('maybe'), Kw1('case'), Kw1(foo)},
        {Ftrs2, Kw2('maybe'), Kw2('case')},
        {Ftrs3, Kw3('maybe'), Kw3('else')},
        {Ftrs4, Kw4('maybe'), Kw4('case')},
        BadOpt,
        BadUpd,
        InfoErr,
        length(erl_features:module_info(exports))
    }.

test_otp_internal() ->
    {
        otp_internal:obsolete(auth, cookie, 0),
        otp_internal:obsolete(erlang, now, 0),
        otp_internal:obsolete(erlang, get_stacktrace, 0),
        otp_internal:obsolete(erlang, list_to_atom, 1),
        otp_internal:obsolete(lists, zf, 2),
        otp_internal:obsolete(random, uniform, 1),
        otp_internal:obsolete(pg2, create, 1),
        otp_internal:obsolete(http_uri, foo, 9),
        otp_internal:obsolete(lists, reverse, 1),
        otp_internal:obsolete_type(ssl, prf_random, 0),
        otp_internal:obsolete_type(crypto, hmac_state, 0),
        otp_internal:obsolete_type(erl_scan, line, 0),
        otp_internal:obsolete_type(http_uri, host, 0),
        otp_internal:obsolete_type(lists, foo, 0),
        otp_internal:obsolete_callback(gen_server, format_status, 2),
        otp_internal:obsolete_callback(gen_fsm, init, 1),
        otp_internal:obsolete_callback(gen_server, init, 1),
        length(otp_internal:module_info(exports))
    }.

test_logger_filters() ->
    EvInfo = #{level => info, msg => {string, "hi"}, meta => #{domain => [otp, sasl], gl => self()}},
    EvErr = #{level => error, msg => {string, "boom"}, meta => #{}},
    EvProg = #{level => info, msg => {report, #{label => {application_controller, progress}}}, meta => #{}},
    BadRes = try logger_filters:level(EvInfo, {bogus, eq, info}) of
        _ -> unexpected
    catch error:badarg -> badarg end,
    {
        logger_filters:level(EvInfo, {log, gteq, info}) =:= EvInfo,
        logger_filters:level(EvErr, {stop, gt, info}),
        logger_filters:level(EvInfo, {stop, gt, error}),
        logger_filters:level(EvInfo, {stop, lteq, info}),
        logger_filters:domain(EvInfo, {stop, sub, [otp]}),
        logger_filters:domain(EvInfo, {stop, super, [otp, sasl, extra]}),
        logger_filters:domain(EvInfo, {stop, equal, [otp, sasl]}),
        logger_filters:domain(EvInfo, {stop, not_equal, [other]}),
        logger_filters:domain(EvErr, {stop, undefined, []}),
        logger_filters:domain(EvErr, {stop, sub, [otp]}),
        logger_filters:progress(EvProg, stop),
        logger_filters:progress(EvInfo, stop),
        logger_filters:remote_gl(EvInfo, stop),
        BadRes,
        length(logger_filters:module_info(exports))
    }.

test_prim_tty_sighandler() ->
    St = #{parent => self(), reader => my_reader_ref},
    {ok, St1} = prim_tty_sighandler:init(St),
    {ok, St2} = prim_tty_sighandler:handle_event(sigwinch, St1),
    {ok, St3} = prim_tty_sighandler:handle_event(sigcont, St2),
    {ok, St4} = prim_tty_sighandler:handle_event(sigterm, St3),
    M1 = receive X1 -> X1 after 100 -> timeout end,
    M2 = receive X2 -> X2 after 100 -> timeout end,
    M3 = receive X3 -> X3 after 10 -> none end,
    {ok, ok, St5} = prim_tty_sighandler:handle_call(ping, St4),
    {ok, St6} = prim_tty_sighandler:code_change(v1, St5, []),
    {
        St1 =:= St,
        St6 =:= St,
        M1,
        M2,
        M3,
        length(prim_tty_sighandler:module_info(exports))
    }.

test_auth() ->
    %% Non-distributed node behavior + gen_server callback verification
    C0 = auth:cookie(),
    GC0 = auth:get_cookie(),
    GC1 = auth:get_cookie(other@host),
    IA0 = auth:is_auth(node()),
    SetErr = try auth:set_cookie(secret) of
        _ -> unexpected
    catch error:distribution_not_started -> distribution_not_started end,
    {ok, St0} = auth:init([]),
    {reply, hello, St1} = auth:handle_call(echo, {self(), tag}, St0),
    {reply, true, St2} = auth:handle_call({set_our_cookie, my_secret}, {self(), tag}, St1),
    {reply, my_secret, St3} = auth:handle_call(get_our_cookie, {self(), tag}, St2),
    {reply, true, St4} = auth:handle_call({set_cookie, peer@host, peer_secret}, {self(), tag}, St3),
    {reply, peer_secret, St5} = auth:handle_call({get_cookie, peer@host}, {self(), tag}, St4),
    {reply, my_secret, St6} = auth:handle_call({get_cookie, unknown@host}, {self(), tag}, St5),
    {noreply, St7} = auth:handle_info(ignored_msg, St6),
    {ok, St8} = auth:code_change(v1, St7, []),
    TermRes = auth:terminate(normal, St8),
    {
        C0, GC0, GC1, IA0, SetErr, TermRes,
        length(auth:module_info(exports))
    }.

test_kernel_refc() ->
    {ok, St0} = kernel_refc:init([]),
    {reply, R1, St1} = kernel_refc:handle_call({scheduler_wall_time, self(), true}, from, St0),
    {reply, R2, St2} = kernel_refc:handle_call({scheduler_wall_time, self(), true}, from, St1),
    {reply, R3, St3} = kernel_refc:handle_call({scheduler_wall_time, self(), false}, from, St2),
    {reply, R4, St4} = kernel_refc:handle_call({scheduler_wall_time, self(), false}, from, St3),
    {reply, R5, St5} = kernel_refc:handle_call(unknown_req, from, St4),
    {noreply, St6} = kernel_refc:handle_cast(ignored, St5),
    {reply, R6, St7} = kernel_refc:handle_call({scheduler_wall_time, self(), true}, from, St6),
    {noreply, St8} = kernel_refc:handle_info({'DOWN', make_ref(), process, self(), normal}, St7),
    {ok, St9} = kernel_refc:code_change(v1, St8, []),
    TRes = kernel_refc:terminate(normal, St9),
    {
        St0, R1, R2, R3, R4, R5, R6,
        maps:get(scheduler_wall_time, St4),
        maps:get(scheduler_wall_time, St8),
        St9 =:= St8,
        TRes,
        length(kernel_refc:module_info(exports))
    }.
