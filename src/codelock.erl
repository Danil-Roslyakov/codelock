-module(codelock).
-behaviour(gen_statem).

-export([start_link/0, stop/0]).
-export([button/1, change_code/1, change_code/2]).
-export([init/1, callback_mode/0, terminate/3]).
-export([locked/3, open/3, suspended/3]).

-define(LOCKED, locked).
-define(OPEN, open).
-define(SUSPENDED, suspended).
-define(TIMEOUT, 10000).

%% API

start_link() ->
    gen_statem:start_link({local, ?MODULE}, ?MODULE, [], []).

stop() ->
    gen_statem:stop(?MODULE).

button(Button) ->
    gen_statem:call(?MODULE, {button, Button}).

change_code(NewCode) ->
    gen_statem:call(?MODULE, {change_code, NewCode}).

change_code(OldCode, NewCode) ->
    gen_statem:call(?MODULE, {change_code, OldCode, NewCode}).

%% Callbacks

init([]) ->
    DefaultCode = [1,2,3,4],
    {ok, ?LOCKED, #{code => DefaultCode, attempts => 0}}.

callback_mode() ->
    state_functions.

terminate(_Reason, _State, _Data) ->
    ok.

locked({call, From}, {button, Button}, Data = #{code := Code, attempts := Attempts}) ->
    case get(digits) of
        undefined ->
            put(digits, [Button]);
        Digits ->
            put(digits, Digits ++ [Button])
    end,
    
    CurrentDigits = get(digits),
    
    if
        length(CurrentDigits) == length(Code) ->
            erase(digits),
            if
                CurrentDigits == Code ->
                    {next_state, ?OPEN, Data#{attempts := 0},
                     [{reply, From, ok}]};
                true ->
                    NewAttempts = Attempts + 1,
                    if
                        NewAttempts >= 3 ->
                            {next_state, ?SUSPENDED, Data#{attempts := 0},
                             [{reply, From, {error, too_many_attempts}},
                              {state_timeout, ?TIMEOUT, suspend_timeout}]};
                        true ->
                            {keep_state, Data#{attempts := NewAttempts},
                             [{reply, From, {error, wrong_code}}]}
                    end
            end;
        true ->
            {keep_state, Data, [{reply, From, continue}]}
    end;

locked({call, From}, {change_code, _OldCode, _NewCode}, Data) ->
    {keep_state, Data, [{reply, From, {error, must_be_open_to_change_code}}]};

locked({call, From}, {change_code, _NewCode}, Data) ->
    {keep_state, Data, [{reply, From, {error, must_be_open_to_change_code}}]};

locked(StateType, Event, Data) ->
    handle_unknown(StateType, Event, Data).

open({call, From}, {button, _Button}, Data) ->
    erase(digits),
    {next_state, ?LOCKED, Data, [{reply, From, {ok, locked}}]};

open({call, From}, {change_code, NewCode}, Data = #{code := _OldCode}) ->
    {next_state, ?OPEN, Data#{code := NewCode}, [{reply, From, {ok, code_changed}}]};

open({call, From}, {change_code, OldCode, NewCode}, Data = #{code := Code}) ->
    if
        OldCode == Code ->
            {next_state, ?OPEN, Data#{code := NewCode}, [{reply, From, {ok, code_changed}}]};
        true ->
            {keep_state, Data, [{reply, From, {error, wrong_old_code}}]}
    end;

open(StateType, Event, Data) ->
    handle_unknown(StateType, Event, Data).

suspended({call, From}, {button, _Button}, Data) ->
    {keep_state, Data, [{reply, From, {error, suspended}}]};

suspended(state_timeout, suspend_timeout, Data) ->
    erase(digits),
    {next_state, ?LOCKED, Data#{attempts := 0}};

suspended(StateType, Event, Data) ->
    handle_unknown(StateType, Event, Data).

handle_unknown(_StateType, Event, Data) ->
    {keep_state, Data, [{reply, {error, {unknown_event, Event}}}]}.