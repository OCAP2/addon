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
OCAP_test_markerCommands = [];
OCAP_extension_fnc_sendData = {
  params ["_command", ["_args", []]];
  if (_command in [":MARKER:CREATE:", ":MARKER:STATE:", ":MARKER:DELETE:"] && {(_args # 0) find "ocap_marker_test_" == 0}) then {
    OCAP_test_markerCommands pushBack [_command, _args # 0];
  };
  ""
};

OCAP_test_markerEvents = [];
private _observer = ["OCAP_handleMarker", {
  params ["_event", "_name"];
  if (_name find "ocap_marker_test_" == 0) then {OCAP_test_markerEvents pushBack [_event, _name]};
}] call CBA_fnc_addEventHandler;

private _initialExcluded = "ocap_marker_test_initial_empty";
private _initialKept = "ocap_marker_test_initial_kept";
private _excluded = "ocap_marker_test_empty";
private _kept = "ocap_marker_test_kept";
private _transient = "ocap_marker_test_transient";
private _rejected = "ocap_marker_test_direct";
private _error = "";

try {
  createMarker [_initialExcluded, [500, 500, 0]] setMarkerType "Empty";
  createMarker [_initialKept, [510, 510, 0]] setMarkerType "mil_dot";
  // Let delayed creation events finish before triggering the initial marker scan.
  sleep 3;
  OCAP_test_markerEvents = [];
  OCAP_recorder_captureFrameNo = 100;
  OCAP_recorder_recording = true;
  OCAP_recorder_startTime = time;

  private _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; _initialKept in OCAP_recorder_trackedMarkers || {diag_tickTime > _deadline}};
  [OCAP_test_markerCommands isEqualTo [[":MARKER:CREATE:", _initialKept]], "initial scan records only the allowed type"] call _assert;
  [OCAP_test_markerEvents isEqualTo [["CREATED", _initialKept]], "initial scan filters before dispatching its event"] call _assert;

  [[_excluded, _kept, _transient], {
    params ["_excluded", "_kept", "_transient"];
    createMarker [_excluded, [520, 520, 0]] setMarkerType "Empty";
    createMarker [_transient, [530, 530, 0]] setMarkerType "Empty";
    deleteMarker _transient;
    createMarker [_kept, [540, 540, 0]] setMarkerType "mil_dot";
  }] remoteExecCall ["call", _markerOwner];

  _deadline = diag_tickTime + 15;
  waitUntil {sleep 0.05; _kept in OCAP_recorder_trackedMarkers || {diag_tickTime > _deadline}};
  [OCAP_test_markerCommands isEqualTo [[":MARKER:CREATE:", _initialKept], [":MARKER:CREATE:", _kept]], "delayed creation records the allowed type only"] call _assert;
  [!(["CREATED", _excluded] in OCAP_test_markerEvents) && {!(["CREATED", _transient] in OCAP_test_markerEvents)}, "origin suppresses excluded and deleted markers before dispatch"] call _assert;

  private _baseline = OCAP_recorder_trackedMarkerStates get _kept;
  ["OCAP_handleMarker", ["CREATED", _rejected, objNull, [550, 550, 0], "Empty", "ICON", [1, 1], 0, "Solid", "Default", 1, ""]] call CBA_fnc_localEvent;
  ["OCAP_handleMarker", ["UPDATED", _kept, objNull, [540, 540, 0], "Empty", "ICON", [1, 1], 0, "Solid", "#000000", 1, "ignored"]] call CBA_fnc_localEvent;
  [!(_rejected in OCAP_recorder_trackedMarkers) && {!(_rejected in OCAP_recorder_trackedMarkerStates)} && {
    (OCAP_recorder_trackedMarkerStates get _kept) isEqualTo _baseline && {count OCAP_test_markerCommands == 2}
  }, "server rejects direct excluded creates and updates without changing tracking state"] call _assert;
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
  [([_kept, _excluded, _initialExcluded, _transient] findIf {
    _x in OCAP_recorder_trackedMarkers || {_x in OCAP_recorder_trackedMarkerStates}
  }) == -1, "excluded and deleted markers leave no tracking state"] call _assert;
} catch {
  _error = _exception;
};

deleteMarker _initialKept;
OCAP_recorder_recording = false;
OCAP_recorder_startTime = nil;
OCAP_recorder_captureFrameNo = _originalFrame;
{deleteMarker _x} forEach [_kept, _excluded, _initialExcluded, _transient];
["OCAP_handleMarker", _observer] call CBA_fnc_removeEventHandler;
OCAP_extension_fnc_sendData = _originalSend;
if (_error isNotEqualTo "") then {
  diag_log format ["[OCAP marker types] FAIL: %1", _error];
} else {
  diag_log "[OCAP marker types] ALL TESTS PASSED";
};
