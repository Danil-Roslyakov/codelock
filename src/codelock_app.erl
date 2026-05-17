%%%-------------------------------------------------------------------
%% @doc codelock public API
%% @end
%%%-------------------------------------------------------------------

-module(codelock_app).

-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    codelock_sup:start_link().

stop(_State) ->
    ok.

%% internal functions
