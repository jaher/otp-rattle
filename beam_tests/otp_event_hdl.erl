-module(otp_event_hdl).
-behaviour(gen_event).
-export([init/1, handle_event/2, handle_call/2, handle_info/2, terminate/2]).

init(N) -> {ok, N}.
handle_event({add, K}, N) -> {ok, N + K};
handle_event(_, N) -> {ok, N}.
handle_call(get, N) -> {ok, N, N}.
handle_info(_, N) -> {ok, N}.
terminate(_, _) -> ok.
