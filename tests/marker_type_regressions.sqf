// Run on a fresh multiplayer server. A supplied network owner exercises the
// marker handlers on that machine. See tests/README.md for the mission settings.
params [["_markerOwner", 2, [0]]];
if (!isServer || {!isMultiplayer}) exitWith {throw "Run on a multiplayer server"};
if (!isNil "OCAP_recorder_startTime" || {OCAP_recorder_recording}) exitWith {throw "Disable auto-start and use a fresh mission"};
if (OCAP_recorder_excludeMarkerTypeList isNotEqualTo ["Empty"]) exitWith {throw "Set OCAP_settings_excludeMarkerTypeFromRecord to ['Empty'] in the mission"};
if (isFinal OCAP_extension_fnc_sendData) exitWith {throw "Use the test build described in tests/README.md"};

private _assert = {
  params ["_condition", "_description"];
  if (!_condition) then {throw _description};
  diag_log format ["[OCAP marker types] PASS: %1", _description];
};
private _originalSend = OCAP_extension_fnc_sendData;
private _originalFrame = OCAP_recorder_captureFrameNo;
private _originalSessionReady = OCAP_extension_sessionReady;
OCAP_test_markerCommands = [];
OCAP_test_markerCreates = createHashMap;
OCAP_extension_fnc_sendData = {
  params ["_command", ["_args", []]];
  if (_command in [":MARKER:CREATE:", ":MARKER:STATE:", ":MARKER:DELETE:"] && {(_args # 0) find "ocap_marker_test_" == 0}) then {
    OCAP_test_markerCommands pushBack [_command, _args # 0];
    if (_command isEqualTo ":MARKER:CREATE:") then {
      OCAP_test_markerCreates set [_args # 0, +_args];
    };
  };
  ""
};

OCAP_test_markerEvents = [];
private _observer = ["OCAP_handleMarker", {
  params ["_event", "_name"];
  if (_name find "ocap_marker_test_" == 0) then {OCAP_test_markerEvents pushBack [_event, _name]};
}] call CBA_fnc_addEventHandler;

private _initialExcluded = "ocap_marker_test_initial_empty";
private _laterReveal = "ocap_marker_test_next_recording";
private _initialKept = "ocap_marker_test_initial_kept";
private _excluded = "ocap_marker_test_empty";
private _scriptedReveal = "ocap_marker_test_scripted_reveal";
private _kept = "ocap_marker_test_kept";
private _transient = "ocap_marker_test_transient";
private _rejected = "ocap_marker_test_direct";
private _group = createGroup [west, false];
private _creator = _group createUnit ["B_Soldier_F", [490, 490, 0], [], 0, "NONE"];
private _replacement = objNull;
private _error = "";

try {
  createMarker [_initialExcluded, [500, 500, 0], 0, _creator] setMarkerType "Empty";
  createMarker [_laterReveal, [505, 505, 0], 0, _creator] setMarkerType "Empty";
  createMarker [_initialKept, [510, 510, 0]] setMarkerType "mil_dot";
  // Let delayed creation events finish before triggering the initial marker scan.
  sleep 3;
  OCAP_test_markerEvents = [];
  OCAP_extension_sessionReady = true;
  OCAP_recorder_recording = true;
  call OCAP_recorder_fnc_captureLoop;

  private _deadline = diag_tickTime + 15;
  waitUntil {
    sleep 0.05;
    (_initialKept in OCAP_recorder_trackedMarkers && {!isNil {_creator getVariable "OCAP_id"}}) || {diag_tickTime > _deadline}
  };
  call OCAP_recorder_fnc_removeCaptureHandlers;
  private _creatorId = _creator getVariable ["OCAP_id", -1];
  [_creatorId >= 0, "recorder assigned the startup marker creator an ID"] call _assert;
  [OCAP_test_markerCommands isEqualTo [[":MARKER:CREATE:", _initialKept]], "initial scan records only the allowed type"] call _assert;
  [OCAP_test_markerEvents isEqualTo [["CREATED", _initialKept]], "initial scan filters before dispatching its event"] call _assert;

  [[_excluded, _scriptedReveal, _kept, _transient], {
    params ["_excluded", "_scriptedReveal", "_kept", "_transient"];
    createMarker [_excluded, [520, 520, 0]] setMarkerType "Empty";
    createMarker [_scriptedReveal, [525, 525, 0]] setMarkerType "Empty";
    createMarker [_transient, [530, 530, 0]] setMarkerType "Empty";
    deleteMarker _transient;
    createMarker [_kept, [540, 540, 0]] setMarkerType "mil_dot";
  }] remoteExecCall ["call", _markerOwner];

  _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; _kept in OCAP_recorder_trackedMarkers || {diag_tickTime > _deadline}};
  [OCAP_test_markerCommands isEqualTo [[":MARKER:CREATE:", _initialKept], [":MARKER:CREATE:", _kept]], "delayed creation records the allowed type only"] call _assert;
  [(["DEFERRED", _excluded] in OCAP_test_markerEvents) && {["DEFERRED", _scriptedReveal] in OCAP_test_markerEvents} && {
    !(["CREATED", _excluded] in OCAP_test_markerEvents) && {!(["CREATED", _transient] in OCAP_test_markerEvents)}
  }, "origin defers excluded scripted markers without sending their creation"] call _assert;

  private _baseline = OCAP_recorder_trackedMarkerStates get _kept;
  ["OCAP_handleMarker", ["CREATED", _rejected, objNull, [550, 550, 0], "Empty", "ICON", [1, 1], 0, "Solid", "Default", 1, ""]] call CBA_fnc_localEvent;
  ["OCAP_handleMarker", ["UPDATED", _kept, objNull, [540, 540, 0], "Empty", "ICON", [1, 1], 0, "Solid", "#000000", 1, "ignored"]] call CBA_fnc_localEvent;
  [!(_rejected in OCAP_recorder_trackedMarkers) && {!(_rejected in OCAP_recorder_trackedMarkerStates)} && {
    (OCAP_recorder_trackedMarkerStates get _kept) isEqualTo _baseline && {count OCAP_test_markerCommands == 2}
  }, "server rejects direct excluded creates and updates without changing tracking state"] call _assert;
  ["OCAP_handleMarker", ["UPDATED", "ocap_marker_test_unknown", objNull, [550, 550, 0], "mil_dot", "ICON", [1, 1], 0, "Solid", "#000000", 1, ""]] call CBA_fnc_localEvent;
  [count OCAP_test_markerCommands == 2, "an update for an unknown marker does not create it"] call _assert;
  OCAP_test_markerEvents = [];

  [[_kept, _excluded], {
    params ["_kept", "_excluded"];
    _kept setMarkerText "kept update";
    _kept setMarkerType "Empty";
    _excluded setMarkerText "excluded update";
    deleteMarker _excluded;
    deleteMarker _kept;
  }] remoteExecCall ["call", _markerOwner];

  _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; [":MARKER:DELETE:", _kept] in OCAP_test_markerCommands || {diag_tickTime > _deadline}};
  [OCAP_test_markerEvents isEqualTo [["UPDATED", _kept], ["DELETED", _excluded], ["DELETED", _kept]], "origin forwards only allowed updates and both deletions"] call _assert;
  [OCAP_test_markerCommands isEqualTo [
    [":MARKER:CREATE:", _initialKept], [":MARKER:CREATE:", _kept], [":MARKER:STATE:", _kept], [":MARKER:DELETE:", _kept]
  ], "a marker that changed to an excluded type can still be deleted from playback"] call _assert;
  [([_kept, _excluded, _initialExcluded, _laterReveal, _scriptedReveal, _transient] findIf {
    _x in OCAP_recorder_trackedMarkers || {_x in OCAP_recorder_trackedMarkerStates}
  }) == -1, "excluded and deleted markers leave no tracking state"] call _assert;
  [!(_excluded in OCAP_recorder_deferredMarkerOwners), "deleting a hidden marker clears its deferred entry"] call _assert;

  deleteVehicle _creator;
  _deadline = diag_tickTime + 5;
  waitUntil {sleep 0.05; isNull _creator || {diag_tickTime > _deadline}};
  [isNull _creator, "the original BLUFOR creator is no longer available at reveal"] call _assert;
  OCAP_recorder_captureFrameNo = 120;
  [[_initialExcluded, _scriptedReveal], {
    {
      _x setMarkerColorLocal "ColorRed";
      _x setMarkerType "hd_objective";
      _x setMarkerText "Revealed objective";
    } forEach _this;
  }] remoteExecCall ["call", _markerOwner];

  _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; count OCAP_test_markerCommands >= 8 || {diag_tickTime > _deadline}};
  private _revealColor = (configFile >> "CfgMarkerColors" >> "ColorRed" >> "color") call BIS_fnc_colorConfigToRGBA call BIS_fnc_colorRGBtoHTML;
  {
    _x params ["_marker", "_ownerId", "_side"];
    private _create = OCAP_test_markerCreates getOrDefault [_marker, []];
    [
      ({_x isEqualTo [":MARKER:CREATE:", _marker]} count OCAP_test_markerCommands) == 1 &&
      {(_create # 2) isEqualTo "hd_objective"} && {(_create # 4) == 120} && {(_create # 7) isEqualTo _revealColor},
      format ["%1 is created exactly once at the reveal frame with the allowed type and a hex color", _marker]
    ] call _assert;
    [
      (_create # 6) isEqualTo _ownerId && {(_create # 9) isEqualTo _side},
      format ["%1 keeps its creator ID and original side at reveal", _marker]
    ] call _assert;
    [
      _marker in OCAP_recorder_trackedMarkers && {!(_marker in OCAP_recorder_deferredMarkerOwners)} &&
      {((OCAP_recorder_trackedMarkerStates get _marker) # 3) isEqualTo "Revealed objective"} &&
      {[":MARKER:STATE:", _marker] in OCAP_test_markerCommands},
      format ["%1 receives ordinary updates after reveal", _marker]
    ] call _assert;
  } forEach [[_initialExcluded, _creatorId, "WEST"], [_scriptedReveal, -1, -1]];

  [[_initialExcluded, _scriptedReveal], {{deleteMarker _x} forEach _this}] remoteExecCall ["call", _markerOwner];
  _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; [":MARKER:DELETE:", _scriptedReveal] in OCAP_test_markerCommands || {diag_tickTime > _deadline}};
  [
    ([_initialExcluded, _scriptedReveal] findIf {
      !([":MARKER:DELETE:", _x] in OCAP_test_markerCommands) || {_x in OCAP_recorder_trackedMarkers} || {_x in OCAP_recorder_trackedMarkerStates}
    }) == -1,
    "revealed markers delete normally and leave no tracking state"
  ] call _assert;

  OCAP_recorder_recording = false;
  call OCAP_recorder_fnc_resetRecording;
  _replacement = _group createUnit ["B_Soldier_F", [495, 495, 0], [], 0, "NONE"];
  OCAP_recorder_nextId = _creatorId;
  OCAP_extension_sessionReady = true;
  OCAP_recorder_recording = true;
  call OCAP_recorder_fnc_captureLoop;

  _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; OCAP_recorder_nextId > _creatorId || {diag_tickTime > _deadline}};
  call OCAP_recorder_fnc_removeCaptureHandlers;
  [OCAP_recorder_nextId > _creatorId, "the next recording assigned the old creator's entity ID to another entity"] call _assert;
  OCAP_recorder_captureFrameNo = 30;
  [_laterReveal, {_this setMarkerType "hd_objective"}] remoteExecCall ["call", _markerOwner];

  _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; _laterReveal in OCAP_test_markerCreates || {diag_tickTime > _deadline}};
  private _create = OCAP_test_markerCreates getOrDefault [_laterReveal, []];
  [
    _create isNotEqualTo [] && {(_create # 4) == 30} && {(_create # 6) == -1} && {(_create # 9) isEqualTo "WEST"},
    "a marker revealed after reset keeps its original side without a previous recording's entity ID"
  ] call _assert;
} catch {
  _error = _exception;
};

deleteMarker _initialKept;
deleteMarker _initialExcluded;
deleteMarker _scriptedReveal;
deleteMarker _laterReveal;
["OCAP_handleMarker", ["DELETED", _rejected, objNull]] call CBA_fnc_localEvent;
call OCAP_recorder_fnc_removeCaptureHandlers;
OCAP_recorder_recording = false;
OCAP_recorder_startTime = nil;
OCAP_recorder_captureFrameNo = _originalFrame;
OCAP_extension_sessionReady = _originalSessionReady;
deleteVehicle _creator;
deleteVehicle _replacement;
deleteGroup _group;
{deleteMarker _x} forEach [_kept, _excluded, _transient];
["OCAP_handleMarker", _observer] call CBA_fnc_removeEventHandler;
OCAP_extension_fnc_sendData = _originalSend;
if (_error isNotEqualTo "") then {
  diag_log format ["[OCAP marker types] FAIL: %1", _error];
} else {
  diag_log "[OCAP marker types] ALL TESTS PASSED";
};
