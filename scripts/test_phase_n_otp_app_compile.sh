#!/usr/bin/env bash
# Phase N: End-to-End Multi-Module OTP Application Compiled Purely by Rattle (`beam_vm -compile`)
# Compiles 3 real Erlang/OTP modules (binary protocol framing + recursive named funs +
# -behaviour(gen_server) + -behaviour(supervisor) + -record + -spec/-type) with ZERO erlc
# and ZERO OTP .beam, then runs the emitted .beam binaries on BOTH:
#   1. Rattle BEAM (with ZERO OTP stdlib/kernel .beam on the code path)
#   2. Real Erlang/OTP 29.2 (passing beam_validator + JIT)
# and asserts exact =:= structural equality!
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BEAM_VM="${BEAM_VM:-$ROOT/build/beam_vm.x86_64}"
TMP_DIR="/tmp/rattle_phase_n_app"
rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR/src" "$TMP_DIR/ebin"

cat > "$TMP_DIR/src/rattle_n_proto.erl" << 'EOF'
-module(rattle_n_proto).
-export([encode_frame/3, decode_frame/1, decode_all/1, named_fun_demo/1]).

-type frame() :: {integer(), integer(), binary()}.

-spec encode_frame(integer(), integer(), binary()) -> binary().
encode_frame(Seq, Delta, Body) ->
    Len = byte_size(Body),
    <<"RPKT", Len:16/big, Seq:32/little, Delta:16/signed-big, Body/binary>>.

-spec decode_frame(binary()) -> {ok, frame(), binary()} | {error, bad_frame}.
decode_frame(<<"RPKT", Len:16/big, Seq:32/little, Delta:16/signed-big, Body:Len/binary, Rest/binary>>) ->
    {ok, {Seq, Delta, Body}, Rest};
decode_frame(_) ->
    {error, bad_frame}.

decode_all(<<>>) ->
    [];
decode_all(Bin) ->
    case decode_frame(Bin) of
        {ok, Frame, Rest} -> [Frame | decode_all(Rest)];
        {error, _} -> [bad]
    end.

named_fun_demo(Scale) ->
    %% Recursive named fun capturing outer `Scale`
    SumScaled = fun Loop([]) -> 0;
                    Loop([H | T]) -> (H * Scale) + Loop(T)
                end,
    Fib = fun F(0) -> 0;
              F(1) -> 1;
              F(N) -> F(N - 1) + F(N - 2)
          end,
    {SumScaled([1, 2, 3, 4]), Fib(10)}.
EOF

cat > "$TMP_DIR/src/rattle_n_srv.erl" << 'EOF'
-module(rattle_n_srv).
-behaviour(gen_server).
-export([start_link/0, push_packet/1, snapshot/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

-record(st, {count = 0, items = []}).

start_link() ->
    gen_server:start_link({local, rattle_n_srv}, rattle_n_srv, [], []).

push_packet(Bin) ->
    gen_server:call(rattle_n_srv, {push, Bin}).

snapshot() ->
    gen_server:call(rattle_n_srv, snapshot).

init([]) ->
    {ok, #st{count = 0, items = []}}.

handle_call({push, Bin}, _From, St) ->
    case rattle_n_proto:decode_frame(Bin) of
        {ok, Frame, <<>>} ->
            NewItems = [Frame | St#st.items],
            NewCnt = St#st.count + 1,
            {reply, {ok, NewCnt}, #st{count = NewCnt, items = NewItems}};
        _ ->
            {reply, {error, invalid}, St}
    end;
handle_call(snapshot, _From, St) ->
    {reply, {St#st.count, lists:reverse(St#st.items)}, St}.

handle_cast(_Msg, St) ->
    {noreply, St}.

handle_info(_Info, St) ->
    {noreply, St}.

terminate(_Reason, _St) ->
    ok.
EOF

cat > "$TMP_DIR/src/rattle_n_sup.erl" << 'EOF'
-module(rattle_n_sup).
-behaviour(supervisor).
-export([start_link/0, init/1, run_e2e/0]).

start_link() ->
    supervisor:start_link({local, rattle_n_sup}, rattle_n_sup, []).

init([]) ->
    Child = #{
        id => srv,
        start => {rattle_n_srv, start_link, []},
        restart => permanent,
        type => worker
    },
    {ok, {#{strategy => one_for_one, intensity => 5, period => 10}, [Child]}}.

wait_restarted(OldPid, 0) -> OldPid;
wait_restarted(OldPid, N) ->
    case whereis(rattle_n_srv) of
        P when is_pid(P), P =/= OldPid -> P;
        _ -> timer:sleep(10), wait_restarted(OldPid, N - 1)
    end.

run_e2e() ->
    P1 = rattle_n_proto:encode_frame(1001, -42, <<"alpha">>),
    P2 = rattle_n_proto:encode_frame(1002, 300, <<"beta_payload">>),
    Stream = <<P1/binary, P2/binary>>,
    Decoded = rattle_n_proto:decode_all(Stream),
    BadRes = rattle_n_proto:decode_frame(<<"NOPE">>),
    NamedRes = rattle_n_proto:named_fun_demo(5),
    {ok, Sup} = start_link(),
    {ok, 1} = rattle_n_srv:push_packet(P1),
    {ok, 2} = rattle_n_srv:push_packet(P2),
    Snap1 = rattle_n_srv:snapshot(),
    %% Kill gen_server worker and verify supervisor restarts it cleanly
    OldPid = whereis(rattle_n_srv),
    exit(OldPid, kill),
    NewPid = wait_restarted(OldPid, 50),
    Restarted = is_pid(NewPid) andalso (NewPid =/= OldPid),
    Snap2 = rattle_n_srv:snapshot(),
    unlink(Sup),
    exit(Sup, shutdown),
    {Decoded, BadRes, NamedRes, Snap1, Restarted, Snap2}.
EOF

echo "=== [1/3] Compiling all 3 OTP modules via pure-Rattle beam_vm -compile (NO erlc, NO OTP .beam) ==="
for M in rattle_n_proto rattle_n_srv rattle_n_sup; do
    OUT="$(qemu-x86_64 "$BEAM_VM" -compile "$TMP_DIR/src/${M}.erl" -o "$TMP_DIR/ebin")"
    echo "  $M => $OUT"
done
ls -lh "$TMP_DIR/ebin/"*.beam

echo "=== [2/3] Running 3-module OTP app on Rattle BEAM (ZERO OTP stdlib/kernel .beam) ==="
RATTLE_OUT="$(qemu-x86_64 "$BEAM_VM" -pa "$TMP_DIR/ebin" -eval rattle_n_sup run_e2e)"
echo "  Rattle output: $RATTLE_OUT"

echo "=== [3/3] Loading & running SAME 3 Rattle-compiled .beam modules on real OTP 29.2 (beam_validator + JIT) ==="
RATTLE_TERM="$RATTLE_OUT" erl -noshell -pa "$TMP_DIR/ebin" -eval '
    Expected = rattle_n_sup:run_e2e(),
    {ok, Toks, _} = erl_scan:string(string:trim(os:getenv("RATTLE_TERM")) ++ "."),
    {ok, Exprs} = erl_parse:parse_exprs(Toks),
    {value, Actual, _} = erl_eval:exprs(Exprs, []),
    case Actual =:= Expected of
        true ->
            io:format("  OTP 29.2 output: ~p~n", [Expected]),
            io:format("PASS: 3-module OTP app compiled purely by Rattle matched real OTP 29.2 (=:=)!~n"),
            halt(0);
        false ->
            io:format("FAIL: MISMATCH~n  OTP   : ~p~n  RATTLE: ~p~n", [Expected, Actual]),
            halt(1)
    end.'

rm -rf "$TMP_DIR"
