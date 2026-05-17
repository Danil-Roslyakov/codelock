%%%-------------------------------------------------------------------
%% @doc codelock top level supervisor.
%% @end
%%%-------------------------------------------------------------------

-module(codelock_sup).

-behaviour(supervisor).

-export([start_link/0]).

-export([init/1]).

-define(SERVER, ?MODULE).

start_link() ->
    supervisor:start_link({local, ?SERVER}, ?MODULE, []).

init([]) ->
    ChildSpec = #{
        id => codelock,
        start => {codelock, start_link, []},
        restart => permanent,
        shutdown => 5000,
        type => worker,
        modules => [codelock]
    },
    {ok, {#{strategy => one_for_one, intensity => 5, period => 10}, [ChildSpec]}}.

%% internal functions
