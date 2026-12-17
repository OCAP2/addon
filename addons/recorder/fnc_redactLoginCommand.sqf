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
  Whitespace is every Unicode White_Space character plus U+FEFF, the set the
  web server trims, so a leading non-breaking space cannot hide the command.
  `trim` alone would not do: it removes only spaces, tabs and line breaks.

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

// Unicode code points of Go's unicode.IsSpace, and U+FEFF, which JavaScript's
// trim removes as well.
private _spaces = [
  9, 10, 11, 12, 13, 32, 133, 160, 5760,
  8192, 8193, 8194, 8195, 8196, 8197, 8198, 8199, 8200, 8201, 8202,
  8232, 8233, 8239, 8287, 12288, 65279
];

private _chars = toArray _text;
private _start = _chars findIf {!(_x in _spaces)};
if (_start < 0) exitWith {_text};

// Slices pass an explicit count: the count became optional only in Arma 2.14,
// and the recorder still supports 2.10.
private _command = toString (_chars select [_start, 6]);
if (toLower _command isNotEqualTo "#login") exitWith {_text};
private _rest = _start + 6;
if ((_chars select [_rest, count _chars - _rest]) findIf {!(_x in _spaces)} < 0) exitWith {_command};
_command + " ********"
