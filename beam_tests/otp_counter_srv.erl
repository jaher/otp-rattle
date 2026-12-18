-module(otp_counter_srv).
-behaviour(gen_server).

-export([start_link/1, inc/1, get/1, crash/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

start_link(InitVal) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, InitVal, []).

inc(N) ->
    gen_server:call(?MODULE, {inc, N}).

get(Pid) ->
    gen_server:call(Pid, get).

crash(Pid) ->
    gen_server:cast(Pid, crash).

init(InitVal) ->
    {ok, InitVal}.

handle_call({inc, N}, _From, State) ->
    New = State + N,
    {reply, New, New};
handle_call(get, _From, State) ->
    {reply, State, State}.

handle_cast(crash, _State) ->
    error(intentional_crash);
handle_cast(_Msg, State) ->
    {noreply, State}.

handle_info(_Info, State) ->
    {noreply, State}.

terminate(_Reason, _State) ->
    ok.
