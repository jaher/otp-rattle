-module(otp_statem_srv).
-behaviour(gen_statem).
-export([callback_mode/0, init/1, ready/3]).

callback_mode() -> state_functions.
init(N) -> {ok, ready, N}.
ready({call, From}, inc, N) ->
    N1 = N + 1,
    {next_state, ready, N1, [{reply, From, N1}]}.
