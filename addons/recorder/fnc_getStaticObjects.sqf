/* ----------------------------------------------------------------------------
FILE: fnc_getStaticObjects.sqf

FUNCTION: OCAP_recorder_fnc_getStaticObjects

Description:
  Server-only scanner that captures mission-placed and Zeus/script-spawned
  static structures (buildings, bunkers, cargo HQs, walls, H-barriers,
  fortifications, towers) so 3D replay renders editor-built compounds such as
  FOBs alongside baked terrain buildings.

  Runs once on recording start (frame 1) and periodically thereafter via a
  lightweight CBA PerFrameHandler to detect newly spawned structures as well
  as deleted or destroyed ones.

Parameters:
  None

Returns:
  Nothing

Examples:
  > call FUNC(getStaticObjects);

Public:
  No

Author:
  IndigoFox, OCAP Improved
---------------------------------------------------------------------------- */
#include "script_component.hpp"

if (!isServer || {!SHOULDSAVEEVENTS} || {!EGVAR(extension,sessionReady)}) exitWith {};
if (!(missionNamespace getVariable [QEGVAR(settings,trackMissionStructures), true])) exitWith {};

if (isNil QGVAR(trackedStructures)) then {
  GVAR(trackedStructures) = createHashMap;
  GVAR(nextStructureId) = 1;
};

private _frame = GVAR(captureFrameNo) max 1;

// 1. Check previously tracked structures for deletion or destruction.
private _toRemove = [];
{
  private _id = _x;
  private _obj = _y;
  if (isNull _obj) then {
    _toRemove pushBack [_id, "deleted"];
  } else {
    if (damage _obj >= 1) then {
      _toRemove pushBack [_id, "destroyed"];
    };
  };
} forEach GVAR(trackedStructures);

{
  _x params ["_id", "_reason"];
  private _removedObj = GVAR(trackedStructures) getOrDefault [_id, objNull];
  if (!isNull _removedObj) then {
    _removedObj setVariable [QGVAR(structureId), nil];
  };
  GVAR(trackedStructures) deleteAt _id;
  [":STRUCTURE:DELETE:", [_frame, _id, _reason]] call EFUNC(extension,sendData);
} forEach _toRemove;

// 2. Discover new mission-placed / Zeus-placed static structures.
// Flag 8 in `8 allObjects 0` selects mission objects only (never baked map objects).
private _candidates = 8 allObjects 0;
if (_candidates isEqualTo []) then {
  _candidates = allMissionObjects "Static";
};

{
  private _obj = _x;
  if (isNull _obj) then { continue };
  if (!isNil {_obj getVariable QGVAR(structureId)}) then { continue };
  if (isObjectHidden _obj) then { continue };
  if (_obj getVariable [QGVARMAIN(exclude), false]) then { continue };
  if (_obj isKindOf "Man" || {_obj isKindOf "AllVehicles"} || {_obj isKindOf "Logic"} || {_obj isKindOf "Helper_Base_F"} || {_obj isKindOf "WeaponHolder"} || {_obj isKindOf "WeaponHolderSimulated"} || {_obj isKindOf "ReammoBox_F"}) then {
    continue;
  };
  if (damage _obj >= 1) then { continue };

  private _modelInfo = getModelInfo _obj;
  private _modelPath = _modelInfo param [1, ""];
  if (_modelPath isEqualTo "") then { continue };

  private _bbox = 0 boundingBoxReal _obj;
  private _bmin = _bbox param [0, [0, 0, 0]];
  private _bmax = _bbox param [1, [0, 0, 0]];
  private _spanX = abs ((_bmax select 0) - (_bmin select 0));
  private _spanY = abs ((_bmax select 1) - (_bmin select 1));
  private _spanZ = abs ((_bmax select 2) - (_bmin select 2));

  // Accept Static subclasses (buildings, walls, bunkers, fortifications) >= 1.2m,
  // or larger Thing/mod structures >= 2.0m wide and >= 1.2m tall; skip tiny clutter.
  private _isStatic = _obj isKindOf "Static";
  if (_isStatic) then {
    if ((_spanX max _spanY) < 1.2 && {_spanZ < 1.2}) then { continue };
  } else {
    if ((_spanX max _spanY) < 2.0 || {_spanZ < 1.2}) then { continue };
  };

  private _id = GVAR(nextStructureId);
  GVAR(nextStructureId) = _id + 1;
  _obj setVariable [QGVAR(structureId), _id];
  GVAR(trackedStructures) set [_id, _obj];

  // modelToWorldWorld [0,0,0] returns exact ASL coordinates of the P3D origin
  // (matching WRP transform_matrx.3 for 1:1 catalog GLB alignment).
  private _pos = _obj modelToWorldWorld [0, 0, 0];
  private _dir = vectorDir _obj;
  private _up = vectorUp _obj;
  private _scale = getObjectScale _obj;

  [":STRUCTURE:CREATE:", [
    _frame,
    _id,
    typeOf _obj,
    _modelPath,
    format ["%1,%2,%3", (_pos select 0) toFixed 2, (_pos select 1) toFixed 2, (_pos select 2) toFixed 2],
    format ["%1,%2,%3", (_dir select 0) toFixed 4, (_dir select 1) toFixed 4, (_dir select 2) toFixed 4],
    format ["%1,%2,%3", (_up select 0) toFixed 4, (_up select 1) toFixed 4, (_up select 2) toFixed 4],
    _scale toFixed 3,
    format ["%1,%2,%3", (_bmin select 0) toFixed 2, (_bmin select 1) toFixed 2, (_bmin select 2) toFixed 2],
    format ["%1,%2,%3", (_bmax select 0) toFixed 2, (_bmax select 1) toFixed 2, (_bmax select 2) toFixed 2]
  ]] call EFUNC(extension,sendData);
} forEach _candidates;
