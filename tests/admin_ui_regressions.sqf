/* Run on the server in a disposable multiplayer mission; see tests/README.md. */
params ["_client"];
if (!isServer || {!canSuspend}) exitWith {throw "Run the tests with server-side execVM"};
if (!isPlayer _client || {owner _client isEqualTo 2}) exitWith {throw "Pass a remote player (not a listen host)"};
if (admin owner _client > 0) exitWith {throw "The client must not be logged in or voted in as admin"};

private _assert = {
  params ["_condition", "_description"];
  if (!_condition) then {throw _description};
  diag_log format ["[OCAP admin UI] PASS: %1", _description];
};
private _subject = "OCAP_diary_adminControls_subject";
private _pid = getPlayerID _client;
private _savedFocus = OCAP_recorder_fnc_setFocusStart;
private _savedList = OCAP_administratorList;
private _savedUI = OCAP_enabledAdministratorUI;
private _error = "";

// The event's work is replaced; only whether the listener lets the call through matters.
OCAP_test_focus = [];
OCAP_recorder_fnc_setFocusStart = {OCAP_test_focus pushBack (_this param [0, -1])};

// The client raises OCAP_setFocusStart with `_frame`, the way a replacement UI would, from
// its own machine (remoteExecutedOwner is the client); the barrier follows from the same sender.
private _raise = {
  params ["_frame"];
  OCAP_test_done = false;
  [_frame, {
    ["OCAP_setFocusStart", [_this]] remoteExecCall ["CBA_fnc_localEvent", 2];
    {OCAP_test_done = true} remoteExecCall ["call", 2];
  }] remoteExecCall ["call", owner _client];
  private _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; OCAP_test_done || {diag_tickTime > _deadline}};
  [OCAP_test_done, format ["client raised the event with frame %1", _frame]] call _assert;
};

// Whether the client's player has the diary entry, asked on the client once it settled.
private _clientHasEntry = {
  params ["_expected"];
  private _deadline = diag_tickTime + 15;
  OCAP_test_entry = !_expected;
  while {OCAP_test_entry isNotEqualTo _expected && {diag_tickTime < _deadline}} do {
    OCAP_test_entry = nil;
    [_subject, {
      [[player diarySubjectExists _this], {OCAP_test_entry = _this select 0}] remoteExecCall ["call", 2];
    }] remoteExecCall ["call", owner _client];
    waitUntil {sleep 0.05; !isNil "OCAP_test_entry" || {diag_tickTime > _deadline}};
    if (isNil "OCAP_test_entry") then {OCAP_test_entry = !_expected};
    if (OCAP_test_entry isNotEqualTo _expected) then {sleep 0.5};
  };
  OCAP_test_entry isEqualTo _expected
};

try {
  // Authorized remote caller (in the administrator list) with the Administrator UI disabled
  OCAP_enabledAdministratorUI = false;
  OCAP_administratorList = [getPlayerUID _client];
  [_pid, "connect"] call OCAP_recorder_fnc_adminUIcontrol;
  [_client getVariable ["OCAP_hasAdminControls", false], "listed player has the controls with the UI disabled"] call _assert;
  [[false] call _clientHasEntry, "client shows no diary entry with the UI disabled"] call _assert;
  [101] call _raise;
  [OCAP_test_focus isEqualTo [101], "authorized remote caller is accepted with the UI disabled"] call _assert;

  // Live off -> on: the entry appears, the rights are unchanged
  OCAP_enabledAdministratorUI = true;
  [_pid, "setting"] call OCAP_recorder_fnc_adminUIcontrol;
  [_client getVariable ["OCAP_hasAdminControls", false], "turning the UI on keeps the controls"] call _assert;
  [[true] call _clientHasEntry, "client shows the diary entry once the UI is on"] call _assert;
  [102] call _raise;
  [OCAP_test_focus isEqualTo [101, 102], "authorized remote caller is accepted with the UI enabled"] call _assert;

  // Live on -> off: the entry goes, the rights stay
  OCAP_enabledAdministratorUI = false;
  [_pid, "setting"] call OCAP_recorder_fnc_adminUIcontrol;
  [[false] call _clientHasEntry, "client loses the diary entry once the UI is off"] call _assert;
  [_client getVariable ["OCAP_hasAdminControls", false], "turning the UI off keeps the controls"] call _assert;
  [103] call _raise;
  [OCAP_test_focus isEqualTo [101, 102, 103], "authorized remote caller is still accepted after the UI is turned off"] call _assert;

  // Unauthorized caller: no longer listed and not an admin ("logout" drops the rights, as for an admin logging out)
  OCAP_administratorList = [];
  [_pid, "logout"] call OCAP_recorder_fnc_adminUIcontrol;
  [!(_client getVariable ["OCAP_hasAdminControls", false]), "logging out drops the controls"] call _assert;
  [104] call _raise;
  [OCAP_test_focus isEqualTo [101, 102, 103], "unauthorized remote caller is rejected with the UI disabled"] call _assert;
  OCAP_enabledAdministratorUI = true;
  [_pid, "setting"] call OCAP_recorder_fnc_adminUIcontrol;
  [!(_client getVariable ["OCAP_hasAdminControls", false]), "turning the UI on grants an unauthorized player no controls"] call _assert;
  [105] call _raise;
  [OCAP_test_focus isEqualTo [101, 102, 103], "unauthorized remote caller is rejected with the UI enabled"] call _assert;
  [[false] call _clientHasEntry, "client still has no diary entry"] call _assert;

  // A server-local call (mission script) is always accepted
  ["OCAP_setFocusStart", [106]] call CBA_fnc_localEvent;
  [OCAP_test_focus isEqualTo [101, 102, 103, 106], "server-local call is accepted"] call _assert;
} catch {
  _error = _exception;
};

OCAP_recorder_fnc_setFocusStart = _savedFocus;
OCAP_administratorList = _savedList;
OCAP_enabledAdministratorUI = _savedUI;
[_pid, "connect"] call OCAP_recorder_fnc_adminUIcontrol;
if (_error isNotEqualTo "") then {
  diag_log format ["[OCAP admin UI] FAIL: %1", _error];
  throw _error;
};
diag_log "[OCAP admin UI] ALL TESTS PASSED";
