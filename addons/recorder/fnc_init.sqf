/* ----------------------------------------------------------------------------
FILE: fnc_init.sqf

FUNCTION: OCAP_recorder_fnc_init

Description:
  Initializes event listeners, event handlers, gathers <OCAP_version> and <OCAP_extension_version>, and kicks off waiters for the auto-start conditions if settings are configured to enable it.

Parameters:
  None

Returns:
  Nothing

Example:
  > call OCAP_recorder_fnc_init

Public:
  No

Author:
  Dell, Zealot, IndigoFox
---------------------------------------------------------------------------- */

#include "script_component.hpp"

// exit if in 3DEN editor (when loaded in PreInit XEH)
if (is3DEN || !isMultiplayer) exitWith {};
// exit if not server
if (!isServer) exitWith {};
// if OCAP is disabled do nothing
if (!GVARMAIN(enabled)) exitWith {};
// if recording has already initialized this session then just start recording, don't re-init
if (!isNil QGVAR(startTime)) exitWith {
  if (!SHOULDSAVEEVENTS) exitWith {};
  call FUNC(startRecording)
};

// VARIABLE: OCAP_recorder_recording
// Global variable that represents whether or not recording is active [Bool]
GVAR(recording) = false;
publicVariable QGVAR(recording);

/*
  VARIABLE: OCAP_recorder_captureFrameNo
  Global variable that represents the current frame number [Number]
*/
GVAR(captureFrameNo) = 0;
publicVariable QGVAR(captureFrameNo);

/*
  VARIABLE: OCAP_recorder_nextId
  Global variable that represents the next available id to assign to a unit or vehicle [Number]
*/
GVAR(nextId) = 0;

// Only an empty-server auto-save may arm the automatic restart path.
GVAR(autoRestartAfterEmptyPending) = false;

/*
  VARIABLE: OCAP_recorder_playerSnapshotState
  Last full player-detail snapshot per "<ocapId>:<kind>", as
  [frameNumber, payload, diffsSinceFullSnapshot]. Used to store follow-up
  snapshots as diffs. [HashMap]
*/
GVAR(playerSnapshotState) = createHashMap;
GVAR(zeusByUid) = createHashMap;
GVAR(zeusLastCamera) = createHashMap;
GVAR(zeusControlledUnits) = createHashMap;



// save static setting values so changes during a mission don't interrupt timeline

/*
  VARIABLE: OCAP_recorder_frameCaptureDelay
  Global variable that represents the delay between frame captures in seconds. Gathered from CBA settings at init. [Number]
*/
GVAR(frameCaptureDelay) = EGVAR(settings,frameCaptureDelay);

/*
  VARIABLE: OCAP_recorder_autoStart
  Global variable that represents whether or not recording should automatically start. Gathered from CBA settings at init. [Bool]
*/
GVAR(autoStart) = EGVAR(settings,autoStart);


/*
  VARIABLE: OCAP_recorder_minMissionTime
  Global variable that represents the minimum mission time in seconds to qualify for saving. Can be overridden by using the <ocap_exportData> CBA event. Gathered from CBA settings at init. [Number]
*/
GVAR(minMissionTime) = EGVAR(settings,minMissionTime);

GVAR(excludeKindList) = parseSimpleArray EGVAR(settings,excludeKindFromRecord);
GVAR(excludeClassList) = parseSimpleArray EGVAR(settings,excludeClassFromRecord);

GVAR(excludeMarkerList) = if (!isNil QEGVAR(settings,excludeMarkerFromRecord)) then {
  parseSimpleArray EGVAR(settings,excludeMarkerFromRecord)
} else {
  []
};

// Used by the server receiver and sent with marker handlers to clients.
GVAR(excludeMarkerTypeList) = if (!isNil QEGVAR(settings,excludeMarkerTypeFromRecord)) then {
  parseSimpleArray EGVAR(settings,excludeMarkerTypeFromRecord)
} else {
  []
};

// Lowercased once here so lookups in the capture loop can be case-insensitive,
// matching how class/kind exclusions behave.
GVAR(excludeVarNameList) = if (!isNil QEGVAR(settings,excludeVarNameFromRecord)) then {
  (parseSimpleArray EGVAR(settings,excludeVarNameFromRecord)) apply {toLower _x}
} else {
  []
};

INFO_4("Settings snapshot — frameCaptureDelay: %1 | autoStart: %2 | minPlayerCount: %3 | minMissionTime: %4",GVAR(frameCaptureDelay),GVAR(autoStart),EGVAR(settings,minPlayerCount),GVAR(minMissionTime));

GVAR(hasACEIsAwake) = !isNil "ace_common_fnc_isAwake";
GVAR(hasACEStableVitals) = !isNil "ace_medical_status_fnc_hasStableVitals";
GVAR(hasACEIsBeingDragged) = !isNil "ace_medical_status_fnc_isBeingDragged";

/*
  VARIABLE: OCAP_version
  Global variable that represents the version of OCAP addon being used [String]
*/
GVARMAIN(version) = QUOTE(VERSION_STR);
publicVariable QGVARMAIN(version);

/*
  VARIABLE: OCAP_extension_version
  Global variable that represents the version of OCAP extension being used [String]
*/
diag_log text "[OCAP] Fetching extension version...";
EGVAR(extension,version) = ([":SYS:VERSION:", []] call EFUNC(extension,sendData));
diag_log text format ["[OCAP] Extension version result: %1 (type: %2)", EGVAR(extension,version), typeName EGVAR(extension,version)];
publicVariable QEGVAR(extension,version);

/*
  VARIABLE: OCAP_recorder_restrictMarkersCompat
  Global variable flag to prevent a client's local markers from being recorded on the server, in the case of the mod Restrict Markers being loaded and enabled. Otherwise, marker recording would create lots of duplicates that hurt playback performance.
*/
GVAR(restrictMarkersCompat) = isClass (configFile >> "CfgPatches" >> "restrict_markers") && {missionNamespace getVariable ["restrict_markers_main_enabled", false]};
publicVariable QGVAR(restrictMarkersCompat);

// Add mission event handlers
call FUNC(addEventMission);

// Add integration event handlers (chat, ACE, TFAR)
call FUNC(addEventIntegrations);
call FUNC(eh_fired_server);
call FUNC(trackTrenches);

call FUNC(trackServicing);

call FUNC(trackConstructions);
call FUNC(telemetryLoop);
[] spawn FUNC(getStaticObjects);

// Check non-JIP players for admin controls, as postInit is too late for <OCAP_recorder_fnc_eh_onUserSelectedPlayer> to fire.
// Wait for getUserInfo to be populated before calling, as it may not be ready during postInit
{
  private _pid = getPlayerID _x;
  [{
    private _info = getUserInfo _this;
    !isNil "_info" && {
      _info isEqualType [] && {
        count _info >= 11 && {
          !isNull (_info param [10, objNull, [objNull]])
        }
      }
    }
  }, {
    [_this, "connect"] call FUNC(adminUIcontrol);
  }, _pid, 30] call CBA_fnc_waitUntilAndExecute;
} forEach allPlayers;

// remoteExec diary creation commands to clients listing version numbers and waiting start state
{
  [{!isNil QGVARMAIN(version) && !isNil QEGVAR(extension,version)}, {
    player createDiarySubject ["OCAPInfo", "OCAP AAR", "\A3\ui_f\data\igui\cfg\simpleTasks\types\whiteboard_ca.paa"];

    ocap_fnc_copyGitHubToClipboard = {copyToClipboard "https://github.com/OCAP2/OCAP"; systemChat "OCAP GitHub link copied to clipboard";};
    EGVAR(diary,about) = player createDiaryRecord [
      "OCAPInfo",
      [
        "About",
        (
          "<font size='20' face='PuristaBold'><font color='#BBBBBB'>OCAP</font><font color='#44AAFF'>2</font></font><br/>" +
          "Addon version: " + GVARMAIN(version) +
          "<br/>" +
          "Extension version: " + (EGVAR(extension,version) # 0) + " (" + (EGVAR(extension,version) # 1) + ", built " + (EGVAR(extension,version) # 2) + ")" +
          "<br/>" +
          "<execute expression='call ocap_fnc_copyGitHubToClipboard;'>https://github.com/OCAP2/OCAP</execute>" +
          "<br/><br/>" +
          "OCAP is a server-side Arma 3 recording suite that provides web-based playback of all units, vehicles, markers, and projectiles present, placed, and fired during a mission." +
          "<br/><br/>" +
          "Recording status can be found in the Status section." +
          "<br/><br/>" +
          "DISCLAIMER: This mission may be recorded and made publicly available at the discretion of the server administrators. Please be aware that your actions during this mission will be tracked and attributed to your in-game username."
        )
      ]
    ];

    EGVAR(diary,status) = player createDiaryRecord [
      "OCAPInfo",
      [
        "Status",
        "OCAP initialized."
      ]
    ];
  }] call CBA_fnc_waitUntilAndExecute;
} remoteExecCall ["call", [0, -2] select isDedicated, true];


// Support both methods of setting mission name.
GVAR(missionName) = getMissionConfigValue ["onLoadName", ""];
if (GVAR(missionName) == "") then {
    GVAR(missionName) = briefingName;
};


// On the dedicated server, the color of the markers is blue
// This overrides it with client data so it's saved properly
{
  _x params ["_name", "_color"];
  profilenamespace setVariable [_name, _color];
} forEach [
  ["map_blufor_r", 0],
  ["map_blufor_g", 0.3],
  ["map_blufor_b", 0.6],
  ["map_independent_r", 0],
  ["map_independent_g", 0.5],
  ["map_independent_b", 0],
  ["map_civilian_r", 0.4],
  ["map_civilian_g", 0],
  ["map_civilian_b", 0.5],
  ["map_unknown_r", 0.7],
  ["map_unknown_g", 0.6],
  ["map_unknown_b", 0],
  ["map_opfor_r", 0.5],
  ["map_opfor_g", 0],
  ["map_opfor_b", 0]
];


// Initialize extension session and log world/mission info
EGVAR(extension,sessionReady) = false;
call EFUNC(extension,initSession);

/*
  Conditional Start Recording
  We'll wait to see if auto-start is enabled and minPlayercount setting is met. This covers scenarios where someone changes the autostart setting during the mission as well, and excludes cases where autostart is disabled.
  If recording hasn't started already, we'll initialize it here assuming the above conditions are met.
  A recording started by other means, whether it already captures (GVAR(startTime) is set) or still registers or holds its registration paused, is left alone.
  Start recording AFTER Briefing screen, so the beginning of the recording matches the start of the actual mission session.
*/
[
  {(getClientStateNumber > 9 && (call FUNC(getAutoStartPlayerCount)) >= EGVAR(settings,minPlayerCount) && GVAR(autoStart)) || !isNil QGVAR(startTime)},
  {
    // Recording started some other way already captures, registers the
    // mission, or is held by a pause; a start now would undo an admin's
    // pause.
    private _held = missionNamespace getVariable [QGVAR(heldByPause), false];
    if (
      isNil QGVAR(startTime) &&
      {!(missionNamespace getVariable [QEGVAR(extension,sessionPending), false])} &&
      {!EGVAR(extension,sessionReady)} &&
      {!_held}
    ) then {
      call FUNC(startRecording);
    };
    // Events are recorded once the capture runs, which waits for the
    // extension to register the mission, or for a pause to be lifted.
    // Give up when that failed.
    [{
      !isNil QGVAR(startTime) || {
        !GVAR(recording) &&
        {!(missionNamespace getVariable [QEGVAR(extension,sessionPending), false])} &&
        {!EGVAR(extension,sessionReady)} &&
        {!(missionNamespace getVariable [QGVAR(heldByPause), false])}
      }
    }, {
      if (isNil QGVAR(startTime)) exitWith {};
      [QGVARMAIN(customEvent), ["generalEvent", "Mission has started!"]] call CBA_fnc_serverEvent;
    }] call CBA_fnc_waitUntilAndExecute;
  }
] call CBA_fnc_waitUntilAndExecute;

// Periodically re-arm auto-start after an empty-server auto-save. Unlike the
// initial waiter above, this handler remains active for the whole mission.
[{
  call FUNC(autoRestartMonitor);
}, 10] call CBA_fnc_addPerFrameHandler;


if (isNil QGVAR(entityMonitorsInitialized)) then {
  call FUNC(entityMonitors);
};
