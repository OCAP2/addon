/* ----------------------------------------------------------------------------
FILE: fnc_redactLoginCommand.sqf

FUNCTION: OCAP_recorder_fnc_redactLoginCommand

Description:
  Masks the server admin password in a `#login` chat command before
  <OCAP_recorder_fnc_handleChatMessage> records it. The recording keeps the
  command, so playback still shows that someone logged in, but everything
  typed after `#login` becomes a fixed mask that does not reveal its length.

  Matches the command in any case, ignoring surrounding whitespace, like the
  OCAP web server, which masks the same way for recordings from older addons.

Parameters:
  _text - The chat message [String]

Returns:
  [String] - The message, unchanged unless it is a `#login` command

Examples:
  > ["#login hunter2"] call FUNC(redactLoginCommand); // "#login ********"
  > ["radio check"] call FUNC(redactLoginCommand); // "radio check"

Public:
  No

Author:
  OCAP contributors
---------------------------------------------------------------------------- */
#include "script_component.hpp"

params [["_text", "", [""]]];

private _message = trim _text;
private _command = _message select [0, 6];
if (toLower _command isNotEqualTo "#login") exitWith {_text};
if (trim (_message select [6]) isEqualTo "") exitWith {_command};
_command + " ********"
