/* ----------------------------------------------------------------------------
FILE: fnc_resetRecording.sqf

FUNCTION: OCAP_recorder_fnc_resetRecording

Description:
  Resets the recording state once a recording was exported or discarded, so
  a new recording can start in the same mission. The next start registers a
  new mission with the extension.

Parameters:
  None

Returns:
  Nothing

Public:
  No

Author:
  Dell, Zealot, IndigoFox, TyroneMF (moved from OCAP_recorder_fnc_exportData)
---------------------------------------------------------------------------- */
#include "script_component.hpp"

GVAR(captureFrameNo) = 0;
publicVariable QGVAR(captureFrameNo);
GVAR(startTime) = nil;
// Clients watch startTime to know a new recording began and their snapshot chain restarted.
publicVariable QGVAR(startTime);
GVAR(playerSnapshotState) = createHashMap;
GVAR(zeusByUid) = createHashMap;
GVAR(zeusLastCamera) = createHashMap;
GVAR(zeusControlledUnits) = createHashMap;
GVAR(zeusPingLast) = createHashMap;
// These trackers survive export, but their entity ids belong to this recording.
GVAR(serviceBaseline) = createHashMap;
GVAR(serviceSessions) = createHashMap;
GVAR(serviceRearmSeen) = createHashMap;
GVAR(staticWeaponSnapshot) = createHashMap;
GVAR(staticDisassembleClaims) = [];
GVAR(staticWeaponSeen) = createHashMap;
// Unrevealed markers keep their original side, but entity IDs may be reused.
{
  if (_y isNotEqualTo []) then {(_y # 1) set [0, -1]};
} forEach (missionNamespace getVariable [QGVAR(deferredMarkerOwners), createHashMap]);
// Clear per-object structure tracking so a same-mission restart captures all structures again.
{
  if (!isNull _y && {!isSimpleObject _y}) then {
    _y setVariable [QGVAR(structureId), nil];
  };
} forEach (missionNamespace getVariable [QGVAR(trackedStructures), createHashMap]);
GVAR(trackedStructures) = createHashMap;
GVAR(trackedStructureKeys) = createHashMap;
GVAR(trackedStructureIdToKey) = createHashMap;
GVAR(nextStructureId) = 1;
GVAR(trackedLasers) = createHashMap;
GVAR(nextLaserId) = 1;
{
  _x setVariable [QGVARMAIN(isInitialized), nil];
  _x setVariable [QGVARMAIN(exclude), nil];
  _x setVariable [QGVARMAIN(id), nil];
  _x setVariable [QGVARMAIN(unitType), nil];
  _x setVariable [QGVAR(lastZeusCuratorId), nil];
  _x setVariable [QGVAR(zeusId), nil];
} count (allUnits + allDeadMen + vehicles);
GVAR(nextId) = 0;
EGVAR(extension,sessionReady) = false;
