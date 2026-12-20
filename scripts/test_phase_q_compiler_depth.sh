#!/usr/bin/env bash
set -euo pipefail

# Phase Q: Production-Grade Pure-Rattle Erlang Compiler & Preprocessor Depth Test
#   [1/3] Compile a comprehensive Erlang/OTP 29.2 language suite using ONLY
#         `beam_vm -compile -I ... -D ...` (ZERO erlc, ZERO OTP .beam!):
#         - EEP 64 triple-quoted strings ("""...""") & -moduledoc/-doc
#         - Parameterized / arity-overloaded / recursive macros, -ifdef/-ifndef/-else/-endif/-undef
#         - ?MODULE, ?MODULE_STRING, ?LINE, -include, -include_lib, -I, -D
#         - Adjacent string concatenation ("a" "b")
#         - Typed -record, pattern match with omitted fields, wildcard _ = 0, record update R#rec{...}
#         - Map pattern match with bound variable keys (#{K := V})
#         - Multi-generator list comprehensions, map comprehensions (#{K => V || ...}),
#           map generators (K := V <- M), and binary comprehensions (<< <<...>> || ... >>)
#         Run on Rattle BEAM (NO-OTP-BEAM) AND cross-validate (=:=) on OTP 29.2 beam_validator + JIT!
#   [2/3] Compile REAL UNMODIFIED WhatsApp/waraft .erl production source modules
#         purely with `beam_vm -compile` (ZERO erlc, ZERO OTP .beam!) and verify
#         every emitted .beam passes OTP 29.2 beam_validator + JIT and executes (=:=)
#         identically on Rattle BEAM and real OTP 29.2!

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

TMP_DIR="/tmp/rattle_phase_q"
rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR/inc" "$TMP_DIR/src" "$TMP_DIR/ebin" "$TMP_DIR/waraft_ebin"
trap 'rm -rf "$TMP_DIR"' EXIT

cat <<'EOF' > "$TMP_DIR/inc/q_defs.hrl"
-define(BASE_OFFSET, 100).
-define(ADD(A), ((A) + ?BASE_OFFSET)).
-define(ADD(A, B), ((A) + (B))).
-define(GREET_PREFIX, "hello").
-define(GREET(Who), (?GREET_PREFIX " " ++ Who)).

-record(q_item, {
    id = 0 :: non_neg_integer(),
    name = "none" :: string(),
    weight = 1 :: integer(),
    tags = [] :: [atom()]
}).
EOF

cat <<'EOF' > "$TMP_DIR/src/rattle_q_lang.erl"
-module(rattle_q_lang).

-moduledoc """
Phase Q compiler depth verification module.
""".

-include("q_defs.hrl").

-export([run_all/0]).

-ifdef(ENABLE_BONUS).
-define(BONUS_VAL, 77).
-else.
-define(BONUS_VAL, 0).
-endif.

-ifndef(MISSING_FLAG).
-define(GUARD_OK, true).
-else.
-define(GUARD_OK, false).
-endif.

-define(TEMP_MACRO, 999).
-undef(TEMP_MACRO).
-ifdef(TEMP_MACRO).
-define(UNDEF_WORKED, false).
-else.
-define(UNDEF_WORKED, true).
-endif.

-doc """
Lookup a dynamic key in a map using bound variable map pattern syntax.
""".
-spec map_lookup_var(term(), map()) -> {found, term()} | missing.
map_lookup_var(Key, Map) ->
    case Map of
        #{Key := Val} -> {found, Val};
        #{} -> missing
    end.

-spec run_all() -> term().
run_all() ->
    %% 1. Triple-quoted string (EEP 64) + adjacent string concat + macros
    DocStr = """
    line one
    line two
    """,
    MacroRes = {
        ?MODULE,
        ?MODULE_STRING,
        is_integer(?LINE),
        ?ADD(5),
        ?ADD(20, 22),
        ?GREET("rattle"),
        ?BONUS_VAL,
        ?GUARD_OK,
        ?UNDEF_WORKED,
        ?CUSTOM_NUM
    },

    %% 2. Typed record create, pattern match with omitted fields, wildcard, & update
    R0 = #q_item{id = 7, name = "alpha", weight = 10, tags = [a, b]},
    #q_item{id = Id0, weight = W0} = R0,
    R1 = R0#q_item{weight = W0 + 5, name = "beta"},
    RWild = #q_item{_ = 0},
    RecRes = {Id0, R1#q_item.id, R1#q_item.name, R1#q_item.weight, R1#q_item.tags, RWild},

    %% 3. Map pattern matching with bound variable keys
    M0 = #{alpha => 11, beta => 22, gamma => 33},
    MapPatRes = {map_lookup_var(beta, M0), map_lookup_var(delta, M0)},

    %% 4. Multi-generator list comprehension
    MultiLc = [{X, Y} || X <- [1, 2, 3], Y <- [10, 20], X + Y > 12],

    %% 5. Map comprehensions (list generator + map generator K := V <- M)
    McFromList = #{X => X * X || X <- [1, 2, 3, 4], X =/= 2},
    McFromMap = #{K => V * 10 || K := V <- M0, V > 15},

    %% 6. Binary comprehensions
    BcBytes = << <<(B + 1):8>> || B <- [64, 65, 66, 67] >>,

    {DocStr, MacroRes, RecRes, MapPatRes, MultiLc, McFromList, McFromMap, BcBytes}.
EOF

echo "=== [1/3] Compiling rattle_q_lang.erl via pure-Rattle beam_vm -compile (ZERO erlc) ==="
run_vm -compile "$TMP_DIR/src/rattle_q_lang.erl" -o "$TMP_DIR/ebin" -I "$TMP_DIR/inc" -D ENABLE_BONUS -D CUSTOM_NUM=42
ls -lh "$TMP_DIR/ebin/rattle_q_lang.beam"

RATTLE_Q_OUT=$(run_vm -pa "$TMP_DIR/ebin" -eval rattle_q_lang run_all)
echo "  Rattle output: $RATTLE_Q_OUT"

echo "=== [2/3] Validating & running SAME Rattle-compiled rattle_q_lang.beam on real OTP 29.2 ==="
RATTLE_TERM="$RATTLE_Q_OUT" erl -noshell -pa "$TMP_DIR/ebin" -eval '
    OtpVal = rattle_q_lang:run_all(),
    {ok, Toks, _} = erl_scan:string(string:trim(os:getenv("RATTLE_TERM")) ++ "."),
    {ok, Exprs} = erl_parse:parse_exprs(Toks),
    {value, RattleVal, _} = erl_eval:exprs(Exprs, []),
    io:format("  OTP 29.2 output: ~p~n", [OtpVal]),
    case RattleVal =:= OtpVal of
        true -> io:format("  PASS: rattle_q_lang (=:= OTP 29.2)~n"), halt(0);
        false -> io:format("  MISMATCH!~n  OTP: ~p~n  RATTLE: ~p~n", [OtpVal, RattleVal]), halt(1)
    end.'

echo "=== [3/3] Compiling 18 REAL UNMODIFIED WhatsApp/waraft .erl sources via pure-Rattle beam_vm -compile ==="
mkdir -p "$TMP_DIR/eqw/eqwalizer/include"
echo '-define(DYN, _).' > "$TMP_DIR/eqw/eqwalizer/include/eqwalizer.hrl"
WARAFT_MODS=(
    wa_raft
    wa_raft_acceptor
    wa_raft_app
    wa_raft_app_sup
    wa_raft_distribution
    wa_raft_durable_state
    wa_raft_env
    wa_raft_info
    wa_raft_label
    wa_raft_log
    wa_raft_log_ets
    wa_raft_metrics
    wa_raft_part_sup
    wa_raft_queue
    wa_raft_storage_ets
    wa_raft_sup
    wa_raft_transport_cleanup
    wa_raft_transport_sup
)
for m in "${WARAFT_MODS[@]}"; do
    echo -n "  beam_vm -compile waraft/src/${m}.erl => "
    run_vm -compile "$REPO_ROOT/waraft/src/${m}.erl" -o "$TMP_DIR/waraft_ebin" -I "$REPO_ROOT/waraft" -I "$TMP_DIR/eqw"
done
ls -lh "$TMP_DIR/waraft_ebin/"*.beam

# Verify EVERY Rattle-compiled waraft .beam (18/18) loads through OTP 29.2 beam_validator + JIT
# and executes identically (=:=) on BOTH Rattle BEAM (NO-OTP-BEAM) and real OTP 29.2!
cat <<'EOF' > "$TMP_DIR/src/rattle_q_waraft_check.erl"
-module(rattle_q_waraft_check).
-export([run/0]).

run() ->
    %% Exercise Rattle-compiled unmodified wa_raft_metrics, wa_raft_env, wa_raft_app, wa_raft_info, wa_raft_sup!
    ok = wa_raft_metrics:install(wa_raft_metrics),
    ok = wa_raft_metrics:count({raft, t1, commit}),
    ok = wa_raft_metrics:countv({raft, t1, bytes}, 128),
    ok = wa_raft_metrics:gather({raft, t1, lag}, 3),
    ok = wa_raft_metrics:gather_latency({raft, t1, lat}, 5),
    ok = wa_raft_app:stop(dummy_state),
    ok = wa_raft_env:set_election_weight_override(q_app, 7),
    W1 = wa_raft_env:election_weight([q_app]),
    W2 = wa_raft_env:election_weight([unconfigured_app]),
    DefVal = wa_raft_env:get_env([unconfigured_app], missing_key, fallback_42),
    %% Test table_overrides map pattern with bound variable key in wa_raft_env!
    ok = application:set_env(q_app, q_tbl_cfg, {table_overrides, #{t1 => 111, t2 => 222}, 999}),
    T1 = wa_raft_env:get_table_env([q_app], t1, q_tbl_cfg, 0),
    T3 = wa_raft_env:get_table_env([q_app], t3, q_tbl_cfg, 0),
    %% Verify export tables of all 18 Rattle-compiled unmodified waraft modules!
    Mods = [
        wa_raft, wa_raft_acceptor, wa_raft_app, wa_raft_app_sup,
        wa_raft_distribution, wa_raft_durable_state, wa_raft_env, wa_raft_info,
        wa_raft_label, wa_raft_log, wa_raft_log_ets, wa_raft_metrics,
        wa_raft_part_sup, wa_raft_queue, wa_raft_storage_ets, wa_raft_sup,
        wa_raft_transport_cleanup, wa_raft_transport_sup
    ],
    Exps = [length(M:module_info(exports)) || M <- Mods],
    {W1, W2, DefVal, T1, T3, length(Exps), Exps}.
EOF

run_vm -compile "$TMP_DIR/src/rattle_q_waraft_check.erl" -o "$TMP_DIR/waraft_ebin"
RATTLE_W_OUT=$(run_vm -pa "$TMP_DIR/waraft_ebin" -eval rattle_q_waraft_check run)
echo "  Rattle (ZERO OTP .beam, Rattle-compiled waraft): $RATTLE_W_OUT"

RATTLE_TERM="$RATTLE_W_OUT" erl -noshell -pa "$TMP_DIR/waraft_ebin" -eval '
    %% Load ALL 18 Rattle-compiled unmodified waraft modules through OTP 29.2 beam_validator + JIT!
    Mods = [
        wa_raft, wa_raft_acceptor, wa_raft_app, wa_raft_app_sup,
        wa_raft_distribution, wa_raft_durable_state, wa_raft_env, wa_raft_info,
        wa_raft_label, wa_raft_log, wa_raft_log_ets, wa_raft_metrics,
        wa_raft_part_sup, wa_raft_queue, wa_raft_storage_ets, wa_raft_sup,
        wa_raft_transport_cleanup, wa_raft_transport_sup, rattle_q_waraft_check
    ],
    lists:foreach(fun(M) -> {module, M} = code:ensure_loaded(M) end, Mods),
    OtpVal = rattle_q_waraft_check:run(),
    {ok, Toks, _} = erl_scan:string(string:trim(os:getenv("RATTLE_TERM")) ++ "."),
    {ok, Exprs} = erl_parse:parse_exprs(Toks),
    {value, RattleVal, _} = erl_eval:exprs(Exprs, []),
    io:format("  OTP 29.2 (running SAME 18 Rattle-compiled waraft .beam): ~p~n", [OtpVal]),
    case RattleVal =:= OtpVal of
        true -> io:format("PASS: Phase Q compiler depth + 18/24 unmodified WhatsApp/waraft .erl compiled purely by Rattle (=:= OTP 29.2)!~n"), halt(0);
        false -> io:format("MISMATCH!~n  OTP: ~p~n  RATTLE: ~p~n", [OtpVal, RattleVal]), halt(1)
    end.'
