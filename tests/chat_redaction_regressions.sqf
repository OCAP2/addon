/* Run on the server in a disposable mission; see tests/README.md. */
if (!isServer) exitWith {throw "Run the tests on the server"};

private _assert = {
  params ["_condition", "_description"];
  if (!_condition) then {throw _description};
  diag_log format ["[OCAP chat redaction] PASS: %1", _description];
};
private _savedSendData = missionNamespace getVariable "OCAP_extension_fnc_sendData";
private _savedFrame = missionNamespace getVariable "OCAP_recorder_captureFrameNo";
private _error = "";

// Intercept extension output, never upload a test recording.
OCAP_test_commands = [];
OCAP_extension_fnc_sendData = {
  params ["_command", ["_args", []]];
  if (_command isEqualTo ":EVENT:CHAT:") then {OCAP_test_commands pushBack +_this};
  ""
};
OCAP_recorder_captureFrameNo = 7;

// Characters the tests cannot type literally.
private _nbsp = toString [160];
private _ideographicSpace = toString [12288];
private _bom = toString [65279];
private _nel = toString [133];

try {
  {
    _x params ["_text", "_expected", "_description"];
    [([_text] call OCAP_recorder_fnc_redactLoginCommand) isEqualTo _expected, _description] call _assert;
  } forEach [
    ["#login hunter2", "#login ********", "the password after #login is masked"],
    ["  #LOGIN Hunter2  ", "#LOGIN ********", "the command matches in any case and around whitespace"],
    ["#loginhunter2", "#login ********", "a password typed without a space is masked too"],
    ["#login", "#login", "a bare #login has nothing to mask"],
    ["#login   ", "#login", "trailing whitespace alone is not a password"],
    ["#login ********", "#login ********", "masking an already masked command changes nothing"],
    ["#logout", "#logout", "#logout carries no password"],
    ["radio check", "radio check", "ordinary chat is unchanged"],
    ["say #login hunter2", "say #login hunter2", "#login inside a sentence is not a command"],
    ["", "", "an empty message stays empty"],
    [_nbsp + "#login hunter2", "#login ********", "a leading non-breaking space does not hide the command"],
    [_bom + _ideographicSpace + _nel + "#LOGIN hunter2", "#LOGIN ********", "any leading Unicode whitespace is skipped"],
    ["#login" + _nbsp + "hunter2", "#login ********", "a non-breaking space before the password still masks it"],
    ["#login" + _nbsp + _ideographicSpace, "#login", "trailing Unicode whitespace alone is not a password"],
    [_nbsp + "#LOGIN", "#LOGIN", "a command at the very end of the message has nothing after it to scan"],
    [_nbsp + "say #login hunter2", _nbsp + "say #login hunter2", "other messages keep their whitespace"],
    [_nbsp, _nbsp, "a message of whitespace alone is unchanged"]
  ];

  [0, 3, "Synthetic Admin", " #login hunter2", objNull, "Synthetic Admin", "0", false, true, 0, 0] call OCAP_recorder_fnc_handleChatMessage;
  [1, 3, "Synthetic Player", "radio check", objNull, "Synthetic Player", "0", false, true, 0, 0] call OCAP_recorder_fnc_handleChatMessage;
  [0, 3, "Synthetic Admin", _nbsp + "#login hunter2", objNull, "Synthetic Admin", "0", false, true, 0, 0] call OCAP_recorder_fnc_handleChatMessage;
  [count OCAP_test_commands == 3, "every chat message reaches the extension"] call _assert;
  private _login = (OCAP_test_commands select 0) select 1;
  [(_login select 5) isEqualTo "#login ********", "the recorded #login command carries no password"] call _assert;
  [(str OCAP_test_commands) find "hunter2" == -1, "the password reaches the extension nowhere"] call _assert;
  [(_login select 0) == 7 && {(_login select 2) == 0} && {(_login select 3) isEqualTo "Synthetic Admin"}, "the masked message keeps its frame, channel and sender"] call _assert;
  [((OCAP_test_commands select 1) select 1 select 5) isEqualTo "radio check", "ordinary chat is recorded as typed"] call _assert;
  [((OCAP_test_commands select 2) select 1 select 5) isEqualTo "#login ********", "a #login behind a non-breaking space reaches the extension masked"] call _assert;
} catch {
  _error = str _exception;
};

OCAP_extension_fnc_sendData = _savedSendData;
OCAP_recorder_captureFrameNo = _savedFrame;
OCAP_test_commands = nil;

if (_error != "") then {
  diag_log format ["[OCAP chat redaction] FAIL: %1", _error];
  throw _error;
};
diag_log "[OCAP chat redaction] ALL TESTS PASSED";
