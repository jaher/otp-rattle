#!/usr/bin/env bash
set -euo pipefail

# Phase V: Deepened 4-Corner Native Rattle Parity (`os`, `heart`, `slave`, `erl_ddll` — NO-OTP-BEAM =:= OTP 29.2)
#          + Closed-Loop Rattle Self-Hosting Execution (`beam_vm -compile` -> `beam_vm` VM == OTP 29.2)
#
#   [1/5] `os`: strict validation (`=`/`\0`/non-string/non-map/negative `max_size`) + `find_executable/2`
#   [2/5] `heart`: full live post-start watchdog state machine (`=:=` real OTP 29.2 `-heart`)
#   [3/5] `slave`: real cooperative live `slave:relay/1` FIFO forwarding + `pseudo/2` validation (`=:=` OTP 29.2)
#   [4/5] `erl_ddll`: REAL `gcc -shared -fPIC` `.so` WITH `DRIVER_INIT` — `load_driver`, `[kill_ports]`,
#         `{error, inconsistent}`, deferred atom-name `'DOWN'` on `unload_driver`, and child-process-exit
#         automatic driver reference release & unload (`=:=` OTP 29.2)
#   [5/5] Closed-loop self-hosted execution: compile an OTP multi-module suite purely with `beam_vm -compile`
#         (ZERO erlc) and run the resulting `.beam` files directly on Rattle BEAM (`NO-OTP-BEAM`) vs OTP 29.2!

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$HOME/.local/bin:$HOME/mamba/envs/dev/bin:$PATH"

BEAM_VM="${BEAM_VM_BIN:-$REPO_ROOT/build/beam_vm.x86_64}"
if [[ "${QEMU+set}" != "set" ]]; then
    if [[ "$(uname -m)" == "x86_64" ]]; then
        QEMU=""
    else
        QEMU="$(command -v qemu-x86_64 || true)"
        [[ -z "$QEMU" && -x "$HOME/.local/bin/qemu-x86_64" ]] && QEMU="$HOME/.local/bin/qemu-x86_64"
    fi
fi
run_vm() {
    if [[ -n "${QEMU:-}" ]]; then
        "$QEMU" "$BEAM_VM" "$@"
    else
        "$BEAM_VM" "$@"
    fi
}

TMP_DIR="/tmp/rattle_phase_v"
rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR/src" "$TMP_DIR/ebin" "$TMP_DIR/drv"
trap 'rm -rf "$TMP_DIR" "$REPO_ROOT/erl_crash.dump"' EXIT

# Build a REAL Linux ELF64 shared library WITH DRIVER_INIT(phase_v_drv) using host gcc + OTP 29.2 erl_driver.h!
ERTS_INC="$(erl -noshell -eval 'io:format("~s/usr/include", [code:root_dir()]), halt().')"
cat <<'EOF' > "$TMP_DIR/drv/phase_v_drv.c"
#include "erl_driver.h"
static ErlDrvData drv_start(ErlDrvPort port, char *buff) { return (ErlDrvData)port; }
static void drv_stop(ErlDrvData handle) {}
static ErlDrvEntry entry = {
    NULL, drv_start, drv_stop, NULL, NULL, NULL,
    "phase_v_drv",
    NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
    ERL_DRV_EXTENDED_MARKER,
    ERL_DRV_EXTENDED_MAJOR_VERSION,
    ERL_DRV_EXTENDED_MINOR_VERSION,
    0, NULL, NULL, NULL, NULL
};
DRIVER_INIT(phase_v_drv) { return &entry; }
EOF
gcc -shared -fPIC -I "$ERTS_INC" "$TMP_DIR/drv/phase_v_drv.c" -o "$TMP_DIR/drv/phase_v_drv.so"

cat <<'EOF' > "$TMP_DIR/src/phase_v_hcb.erl"
-module(phase_v_hcb).
-export([check/0]).
check() -> ok.
EOF

cat <<'EOF' > "$TMP_DIR/src/phase_v_suite.erl"
-module(phase_v_suite).
-export([test_os_validation/0, test_heart_poststart/1, test_slave_live_relay/0, test_ddll_real_so/0]).

is_badarg(Fun) ->
    try Fun(), no_error
    catch error:badarg -> badarg end.

is_any_err(Fun) ->
    try Fun(), no_error
    catch error:_ -> err end.

test_os_validation() ->
    B1 = is_badarg(fun() -> os:putenv("A=B", "1") end),
    B2 = is_badarg(fun() -> os:getenv(123) end),
    B3 = is_badarg(fun() -> os:getenv("A=B") end),
    B4 = is_badarg(fun() -> os:unsetenv("A=B") end),
    B5 = is_badarg(fun() -> os:cmd("true", not_a_map) end),
    B6 = is_badarg(fun() -> os:cmd("true", #{max_size => -1}) end),
    B7 = is_any_err(fun() -> os:find_executable("sh", 123) end),
    F1 = is_list(os:find_executable("sh", "/bin:/usr/bin")),
    F2 = os:find_executable("definitely_no_such_bin_phase_v", "/bin:/usr/bin"),
    {B1, B2, B3, B4, B5, B6, B7, F1, F2}.

test_heart_poststart(StartFirst) ->
    case StartFirst of
        true -> {ok, _} = heart:start();
        false -> ok
    end,
    R1 = heart:get_cmd(),
    R2 = heart:set_cmd("echo phase_v"),
    R3 = heart:get_cmd(),
    R4 = heart:clear_cmd(),
    R5 = heart:get_cmd(),
    R6 = heart:set_cmd(123),
    R7 = heart:get_callback(),
    R8 = heart:set_callback(phase_v_hcb, check),
    R9 = heart:get_callback(),
    R10 = heart:clear_callback(),
    R11 = heart:get_callback(),
    R12 = heart:set_callback(1, 2),
    R13 = heart:get_options(),
    R14 = heart:set_options([check_schedulers]),
    R15 = heart:get_options(),
    R16 = heart:set_options([]),
    R17 = heart:get_options(),
    R18 = heart:set_options([bogus_opt]),
    {ok, HP1} = heart:start(),
    {ok, HP2} = heart:start(),
    SamePid = (HP1 =:= HP2) andalso is_pid(HP1),
    {R1, R2, R3, R4, R5, R6, R7, R8, R9, R10, R11, R12, R13, R14, R15, R16, R17, R18, SamePid}.

test_slave_live_relay() ->
    Self = self(),
    Relay = spawn(fun() -> slave:relay(Self) end),
    Relay ! hello_relay,
    Relay ! {msg, 42},
    Relay ! [1, 2, 3],
    Got = receive
              A -> receive
                       B -> receive
                                C -> {A, B, C}
                            after 500 -> timeout3 end
                   after 500 -> timeout2 end
          after 500 -> timeout1 end,
    exit(Relay, kill),
    P1 = slave:pseudo(node(), []),
    P2 = is_badarg(fun() -> slave:pseudo(node(), [123]) end),
    {Got, P1, P2}.

test_ddll_real_so() ->
    Dir = "/tmp/rattle_phase_v/drv",
    ok = erl_ddll:load_driver(Dir, "phase_v_drv"),
    Opts1 = erl_ddll:info("phase_v_drv", driver_options),
    Perm1 = erl_ddll:info("phase_v_drv", permanent),
    Link1 = erl_ddll:info("phase_v_drv", linked_in_driver),
    Inc1 = erl_ddll:try_load(Dir, "phase_v_drv", [{driver_options, []}]),
    MUn = erl_ddll:monitor(driver, {"phase_v_drv", unloaded}),
    NoEarly = receive {'DOWN', MUn, _, _, _} -> early after 15 -> none end,
    ok = erl_ddll:unload_driver("phase_v_drv"),
    Down1 = receive {'DOWN', MUn, driver, N1, R1} -> {down, N1, R1} after 500 -> timeout end,
    %% Child process load + exit must auto-release driver & fire DOWN!
    Parent = self(),
    Child = spawn(fun() ->
        ok = erl_ddll:load(Dir, "phase_v_drv"),
        Parent ! child_loaded,
        receive die -> ok end
    end),
    receive child_loaded -> ok end,
    MUn2 = erl_ddll:monitor(driver, {"phase_v_drv", unloaded}),
    Child ! die,
    Down2 = receive {'DOWN', MUn2, driver, N2, R2} -> {down2, N2, R2} after 500 -> timeout end,
    %% Immediate DOWN / UP parity
    MUn3 = erl_ddll:monitor(driver, {"no_such_v_drv", unloaded}),
    Down3 = receive {'DOWN', MUn3, driver, N3, R3} -> {down3, N3, R3} after 500 -> timeout end,
    MUn4 = erl_ddll:monitor(driver, {"tcp_inet", unloaded}),
    Up4 = receive {'UP', MUn4, driver, N4, R4} -> {up4, N4, R4} after 500 -> timeout end,
    {Opts1, Perm1, Link1, Inc1, NoEarly, Down1, Down2, Down3, Up4}.
EOF

# Compile purely via Rattle's own compiler (ZERO erlc!)
run_vm -compile "$TMP_DIR/src/phase_v_hcb.erl" -o "$TMP_DIR/ebin" >/dev/null
run_vm -compile "$TMP_DIR/src/phase_v_suite.erl" -o "$TMP_DIR/ebin" >/dev/null

cmp_term() {
    local label="$1"
    local rattle_out="$2"
    local otp_expr="$3"
    local extra_erl="${4:-}"
    RATTLE_TERM="$rattle_out" erl -noshell $extra_erl -pa "$TMP_DIR/ebin" -eval "
        OtpVal = $otp_expr,
        {ok, Toks, _} = erl_scan:string(string:trim(os:getenv(\"RATTLE_TERM\")) ++ \".\"),
        {ok, Exprs} = erl_parse:parse_exprs(Toks),
        {value, RattleVal, _} = erl_eval:exprs(Exprs, []),
        case RattleVal =:= OtpVal of
            true -> io:format(\"  PASS $label (=:= OTP 29.2) => ~p~n\", [OtpVal]), init:stop();
            false -> io:format(\"  FAIL $label!~n  OTP   : ~p~n  RATTLE: ~p~n\", [OtpVal, RattleVal]), halt(1)
        end."
}

echo "=== [1/5] os deep argument/option validation (NO-OTP-BEAM =:= OTP 29.2) ==="
R1=$(run_vm -pa "$TMP_DIR/ebin" -eval phase_v_suite test_os_validation)
cmp_term "[1/5] os_validation" "$R1" "phase_v_suite:test_os_validation()"

echo "=== [2/5] heart live post-start watchdog state machine (NO-OTP-BEAM =:= OTP 29.2 -heart) ==="
# Wrapper 0-arity for beam_vm -eval
cat <<'EOF' > "$TMP_DIR/src/phase_v_heart_run.erl"
-module(phase_v_heart_run).
-export([run/0]).
run() -> phase_v_suite:test_heart_poststart(true).
EOF
run_vm -compile "$TMP_DIR/src/phase_v_heart_run.erl" -o "$TMP_DIR/ebin" >/dev/null
R2=$(run_vm -pa "$TMP_DIR/ebin" -eval phase_v_heart_run run)
cmp_term "[2/5] heart_poststart" "$R2" "phase_v_suite:test_heart_poststart(false)" "-heart"

echo "=== [3/5] slave live relay/1 FIFO forwarding + pseudo/2 validation (NO-OTP-BEAM =:= OTP 29.2) ==="
R3=$(run_vm -pa "$TMP_DIR/ebin" -eval phase_v_suite test_slave_live_relay)
cmp_term "[3/5] slave_live_relay" "$R3" "phase_v_suite:test_slave_live_relay()"

echo "=== [4/5] erl_ddll REAL gcc .so WITH DRIVER_INIT + kill_ports + inconsistent + child-exit auto-unload (NO-OTP-BEAM =:= OTP 29.2) ==="
R4=$(run_vm -pa "$TMP_DIR/ebin" -eval phase_v_suite test_ddll_real_so)
cmp_term "[4/5] erl_ddll_real_so" "$R4" "phase_v_suite:test_ddll_real_so()"

echo "=== [5/5] Closed-loop Rattle self-hosting: compile unmodified OTP stdlib helpers purely in Rattle -> execute on BOTH Rattle BEAM & OTP 29.2 (=:=) ==="
# Copy unmodified OTP 29.2 proplists.erl, ordsets.erl, queue.erl, calendar.erl with renamed module names
# so our Rattle BEAM loads and executes the ACTUAL Rattle-compiled OTP 29.2 Erlang source bytecode (not native stubs)!
STDLIB_SRC="$(erl -noshell -eval 'io:format("~s", [code:lib_dir(stdlib, src)]), halt().')"
STDLIB_INC="$(erl -noshell -eval 'io:format("~s", [code:lib_dir(stdlib, include)]), halt().')"
for m in proplists ordsets queue calendar; do
    sed "s/-module(${m})\./-module(sh_${m})./" "$STDLIB_SRC/${m}.erl" > "$TMP_DIR/src/sh_${m}.erl"
    run_vm -compile "$TMP_DIR/src/sh_${m}.erl" -o "$TMP_DIR/ebin" -I "$STDLIB_INC" >/dev/null
done
cat <<'EOF' > "$TMP_DIR/src/phase_v_selfhost_exec.erl"
-module(phase_v_selfhost_exec).
-export([run/0]).
run() ->
    P = {sh_proplists:get_value(b, [{a, 1}, {b, 2}, c]),
         sh_proplists:get_all_values(k, [{k, 1}, {x, 9}, {k, 2}]),
         sh_proplists:compact([{a, true}, {b, false}])},
    O = {sh_ordsets:union(sh_ordsets:from_list([3, 1, 2]), sh_ordsets:from_list([2, 4])),
         sh_ordsets:intersection(sh_ordsets:from_list([1, 2, 3]), sh_ordsets:from_list([2, 3, 4]))},
    Q0 = sh_queue:from_list([10, 20, 30]),
    {{value, H}, Q1} = sh_queue:out(sh_queue:in(40, Q0)),
    Q = {H, sh_queue:to_list(Q1), sh_queue:len(Q1)},
    C = {sh_calendar:day_of_the_week({2026, 12, 20}),
         sh_calendar:date_to_gregorian_days({2026, 12, 20}),
         sh_calendar:gregorian_days_to_date(sh_calendar:date_to_gregorian_days({2026, 12, 20})),
         sh_calendar:is_leap_year(2024), sh_calendar:is_leap_year(2026)},
    {P, O, Q, C}.
EOF
run_vm -compile "$TMP_DIR/src/phase_v_selfhost_exec.erl" -o "$TMP_DIR/ebin" >/dev/null
R5=$(run_vm -pa "$TMP_DIR/ebin" -eval phase_v_selfhost_exec run)
cmp_term "[5/5] closed_loop_selfhost" "$R5" "phase_v_selfhost_exec:run()"

echo "=== PHASE V COMPLETE: 5 / 5 PASS (DEEPENED 4-CORNER PARITY + CLOSED-LOOP RATTLE SELF-HOSTING =:= OTP 29.2!) ==="
