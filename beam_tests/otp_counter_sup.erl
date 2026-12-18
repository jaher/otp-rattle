-module(otp_counter_sup).
-behaviour(supervisor).

-export([start_link/0, init/1]).

start_link() ->
    supervisor:start_link(?MODULE, []).

init([]) ->
    SupFlags = #{strategy => one_for_one, intensity => 5, period => 60},
    ChildSpecs = [
        #{
            id => counter_worker,
            start => {otp_counter_srv, start_link, [10]},
            restart => permanent,
            shutdown => 5000,
            type => worker,
            modules => [otp_counter_srv]
        }
    ],
    {ok, {SupFlags, ChildSpecs}}.
