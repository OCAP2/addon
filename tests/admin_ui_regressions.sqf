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

// The setting changed as an admin changes it: through CBA, whose change handler applies it to every
// player (OCAP_recorder_fnc_adminUIcontrol's "setting"); a server value above the mission's.
private _setUI = {
  params ["_value"];
  ["OCAP_enabledAdministratorUI", _value, 2, "server"] call CBA_settings_fnc_set;
  [OCAP_enabledAdministratorUI isEqualTo _value, format ["the setting is %1 through CBA", _value]] call _assert;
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
  [false] call _setUI;
  OCAP_administratorList = [getPlayerUID _client];
  [_pid, "connect"] call OCAP_recorder_fnc_adminUIcontrol;
  [_client getVariable ["OCAP_hasAdminControls", false], "listed player has the controls with the UI disabled"] call _assert;
  [[false] call _clientHasEntry, "client shows no diary entry with the UI disabled"] call _assert;
  [101] call _raise;
  [OCAP_test_focus isEqualTo [101], "authorized remote caller is accepted with the UI disabled"] call _assert;

  // Live off -> on: the entry appears, the rights are unchanged
  [true] call _setUI;
  [_client getVariable ["OCAP_hasAdminControls", false], "turning the UI on keeps the controls"] call _assert;
  [[true] call _clientHasEntry, "client shows the diary entry once the UI is on"] call _assert;
  [102] call _raise;
  [OCAP_test_focus isEqualTo [101, 102], "authorized remote caller is accepted with the UI enabled"] call _assert;

  // Live on -> off: the entry goes, the rights stay
  [false] call _setUI;
  [[false] call _clientHasEntry, "client loses the diary entry once the UI is off"] call _assert;
  [_client getVariable ["OCAP_hasAdminControls", false], "turning the UI off keeps the controls"] call _assert;
  [103] call _raise;
  [OCAP_test_focus isEqualTo [101, 102, 103], "authorized remote caller is still accepted after the UI is turned off"] call _assert;

  // On, then off before the client acted on it: the entry it was about to show must not appear
  // later (its show waits for the next frame on the client, the hide doesn't)
  [{
    ["OCAP_enabledAdministratorUI", true, 2, "server"] call CBA_settings_fnc_set;
    ["OCAP_enabledAdministratorUI", false, 2, "server"] call CBA_settings_fnc_set;
  }] call CBA_fnc_directCall;
  [!OCAP_enabledAdministratorUI, "the setting is off again through CBA"] call _assert;
  sleep 3;  // long enough for a stale show to have run
  [[false] call _clientHasEntry, "a show overtaken by a hide leaves no diary entry"] call _assert;
  [true] call _setUI;
  [[true] call _clientHasEntry, "turning the UI on afterwards still shows the entry"] call _assert;
  [false] call _setUI;
  [[false] call _clientHasEntry, "and turning it off removes it"] call _assert;

  // Unauthorized caller: no longer listed and not an admin ("logout" drops the rights, as for an admin logging out)
  OCAP_administratorList = [];
  [_pid, "logout"] call OCAP_recorder_fnc_adminUIcontrol;
  [!(_client getVariable ["OCAP_hasAdminControls", false]), "logging out drops the controls"] call _assert;
  [104] call _raise;
  [OCAP_test_focus isEqualTo [101, 102, 103], "unauthorized remote caller is rejected with the UI disabled"] call _assert;
  [true] call _setUI;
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
["OCAP_enabledAdministratorUI", _savedUI, 2, "server"] call CBA_settings_fnc_set;
[_pid, "connect"] call OCAP_recorder_fnc_adminUIcontrol;
if (_error isNotEqualTo "") then {
  diag_log format ["[OCAP admin UI] FAIL: %1", _error];
  throw _error;
};
diag_log "[OCAP admin UI] ALL TESTS PASSED";
