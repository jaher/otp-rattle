-module(phase_j_wave5e_native).
-export([
    test_prim_tty_and_os_find/0,
    test_edlin_and_expand/0,
    test_group_and_shell_docs/0,
    test_shell_controls/0,
    test_c_and_shell_default/0
]).

%% 1. `prim_tty` (37/37 — promoted PARTIAL -> FULL!) + `os:find_executable/1,2`
test_prim_tty_and_os_find() ->
    W1 = prim_tty:npwcwidth($a),
    W2 = prim_tty:npwcwidth(16#4E2D),
    SW = prim_tty:sizeof_wchar(),
    IsT = is_boolean(prim_tty:isatty(stdout)),
    Sh = os:find_executable("sh"),
    NoBin = os:find_executable("definitely_no_such_exec_xyz_999"),
    {
        W1, W2, SW, IsT,
        is_list(Sh) andalso length(Sh) > 0,
        NoBin,
        length(prim_tty:module_info(exports))
    }.

%% 2. `edlin` (16/16) & `edlin_expand` (11/11)
test_edlin_and_expand() ->
    edlin:init(),
    {more_chars, S0, _} = edlin:start("p> "),
    {more_chars, S1, _} = edlin:edit_line("hi!", S0),
    {more_chars, S2, _} = edlin:edit_line([127], S1),
    CC = edlin:current_chars(S2),
    CL = edlin:current_line(S2),
    Pr = edlin:prompt(S2),
    LB = edlin:length_before(S2),
    LA = edlin:length_after(S2),
    OW = edlin_expand:over_word("lists:rev"),
    B1 = edlin_expand:bif("length"),
    B2 = edlin_expand:bif("custom_fn"),
    SD1 = edlin_expand:shell_default_or_bif("length"),
    SD2 = edlin_expand:shell_default_or_bif("flush"),
    SD3 = edlin_expand:shell_default_or_bif("my_fn"),
    {
        CC, CL, Pr, LB, LA, OW, B1, B2, SD1, SD2, SD3,
        length(edlin:module_info(exports)),
        length(edlin_expand:module_info(exports))
    }.

%% 3. `group` (14/14) & `shell_docs` (20/20)
test_group_and_shell_docs() ->
    GCB = group:callback_mode(),
    Tags = shell_docs:supported_tags(),
    Norm = shell_docs:normalize([{p, [], [<<"hello">>]}]),
    {
        GCB, Tags, Norm,
        length(group:module_info(exports)),
        length(shell_docs:module_info(exports))
    }.

%% 4. `shell` (31/31)
test_shell_controls() ->
    LA = shell:local_allowed(v, [], [s]),
    NLA = shell:non_local_allowed({lists, reverse}, [], [s]),
    PW = shell:prompt_width("1> "),
    MLP = shell:default_multiline_prompt("1> "),
    OldS = shell:strings(false),
    NewS = shell:strings(OldS),
    OldC = shell:catch_exception(true),
    NewC = shell:catch_exception(OldC),
    OldH = shell:history(50),
    NewH = shell:history(OldH),
    OldR = shell:results(10),
    NewR = shell:results(OldR),
    {
        LA, NLA, PW, MLP, OldS, NewS, OldC, NewC, OldH, NewH, OldR, NewR,
        length(shell:module_info(exports))
    }.

%% 5. `c` (54/54) & `shell_default` (76/76)
test_c_and_shell_default() ->
    F1 = c:flush(),
    F2 = shell_default:flush(),
    M1 = is_list(c:memory()),
    M2 = is_integer(c:memory(total)) andalso c:memory(total) >= 0,
    P1 = c:pid(0, 1, 0) =:= list_to_pid("<0.1.0>"),
    P2 = shell_default:pid(0, 2, 0) =:= list_to_pid("<0.2.0>"),
    MM = is_list(c:mm()),
    AC = c:appcall(stdlib, lists, reverse, [[1, 2, 3]]),
    {
        F1, F2, M1, M2, P1, P2, MM, AC,
        length(c:module_info(exports)),
        length(shell_default:module_info(exports))
    }.
