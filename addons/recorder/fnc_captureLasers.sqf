/* ----------------------------------------------------------------------------
FILE: fnc_captureLasers.sqf

FUNCTION: OCAP_recorder_fnc_captureLasers

Description:
  Server-only per-frame sampler that tracks active handheld, vehicle, and UAV
  laser designators (both ACE3 ace_laser emitters with laser codes and vanilla
  Arma 3 LaserTarget objects) and emits delta-compressed :LASER:STATE: and
  :LASER:DELETE: commands to the extension.

  Runs unscheduled inside the capture loop once per capture frame so laser
  beams and target codes stay aligned with entity positions while incurring
  near-zero cost when no lasers are active.

Parameters:
  None

Returns:
  Nothing

Examples:
  > call FUNC(captureLasers);

Public:
  No

Author:
  OCAP Improved
---------------------------------------------------------------------------- */
#include "script_component.hpp"

if (!isServer || {!SHOULDSAVEEVENTS} || {!EGVAR(extension,sessionReady)}) exitWith {};

if (isNil QGVAR(trackedLasers)) then {
  GVAR(trackedLasers) = createHashMap;
  GVAR(nextLaserId) = 1;
};

private _frame = GVAR(captureFrameNo) max 1;

// If tracking is disabled mid-recording, flush any still-active beams so
// playback does not leave them stuck on for the rest of the mission.
if (!(missionNamespace getVariable [QEGVAR(settings,trackLasers), true])) exitWith {
  if (count GVAR(trackedLasers) > 0) then {
    {
      [":LASER:DELETE:", [_frame, _y select 0]] call EFUNC(extension,sendData);
    } forEach GVAR(trackedLasers);
    GVAR(trackedLasers) = createHashMap;
  };
};

private _hasAceLaser = isClass (configFile >> "CfgPatches" >> "ace_laser");
private _hasAceGetCode = _hasAceLaser && {!isNil "ace_laser_fnc_getLaserCode"};
private _aceEmitters = if (_hasAceLaser) then {
  missionNamespace getVariable ["ace_laser_laserEmitters", createHashMap]
} else {
  createHashMap
};

// Map stable emitter key -> [_emitterId, _sideStr, _code, _srcPos, _tgtPos]
private _current = createHashMap;
private _seenTargets = [];

// 1. ACE3 global laser emitter registry (covers handheld, turret, UAV, and
//    secondary-gunner vehicle lasers that vanilla `laserTarget` misses).
{
  private _uuid = _x;
  private _args = _y;
  if !(_args isEqualType []) then { continue };

  private _emitter = _args param [0, objNull, [objNull]];
  private _owner = _args param [1, objNull, [objNull]];
  if (isNull _emitter || {!alive _emitter}) then { continue };

  private _targetObj = _emitter getVariable ["ace_laser_targetObject", objNull];
  if (isNull _targetObj) then { _targetObj = laserTarget _emitter };
  if (isNull _targetObj && {!isNull _owner}) then {
    _targetObj = _owner getVariable ["ace_laser_targetObject", objNull];
    if (isNull _targetObj) then { _targetObj = laserTarget _owner };
  };
  if (isNull _targetObj || {!alive _targetObj}) then { continue };

  _seenTargets pushBack _targetObj;

  private _tgtPos = getPosASL _targetObj;
  if (surfaceIsWater _tgtPos && {(_tgtPos select 2) < 0}) then {
    _tgtPos set [2, 0.25];
  };
  private _srcPos = if (_emitter isKindOf "CAManBase") then {
    eyePos _emitter
  } else {
    getPosASL _emitter
  };

  private _emitterId = _emitter getVariable [QGVARMAIN(id), -1];
  if (_emitterId < 0 && {!isNull _owner}) then {
    _emitterId = _owner getVariable [QGVARMAIN(id), -1];
  };
  private _sideStr = str (side _emitter);
  private _fallbackCode = if (_hasAceGetCode) then {
    [_emitter] call ace_laser_fnc_getLaserCode
  } else {
    _emitter getVariable ["ace_laser_code", 1111]
  };
  private _code = (round (_args param [4, _fallbackCode, [0]])) max 0;

  _current set [format ["ace_%1", _uuid], [_emitterId, _sideStr, _code, _srcPos, _tgtPos]];
} forEach _aceEmitters;

// 2. Vanilla Arma 3 fallback (missions without ACE3, or unlinked LaserTargets).
private _allTargets = allMissionObjects "LaserTarget";
if (_allTargets isNotEqualTo []) then {
  private _potentialOwners = allUnits + vehicles;
  {
    private _targetObj = _x;
    if (isNull _targetObj || {!alive _targetObj}) then { continue };
    if (_targetObj in _seenTargets) then { continue };

    private _ownerIdx = _potentialOwners findIf { (laserTarget _x) isEqualTo _targetObj };
    private _emitter = if (_ownerIdx >= 0) then { _potentialOwners select _ownerIdx } else { objNull };

    private _tgtPos = getPosASL _targetObj;
    if (surfaceIsWater _tgtPos && {(_tgtPos select 2) < 0}) then {
      _tgtPos set [2, 0.25];
    };

    private _srcPos = +_tgtPos;
    private _emitterId = -1;
    private _sideStr = "UNKNOWN";
    private _code = 0;

    if (!isNull _emitter) then {
      _srcPos = if (_emitter isKindOf "CAManBase") then { eyePos _emitter } else { getPosASL _emitter };
      _emitterId = _emitter getVariable [QGVARMAIN(id), -1];
      _sideStr = str (side _emitter);
      if (_hasAceLaser) then {
        private _rawCode = if (_hasAceGetCode) then {
          [_emitter] call ace_laser_fnc_getLaserCode
        } else {
          _emitter getVariable ["ace_laser_code", 1111]
        };
        _code = (round _rawCode) max 0;
      };
    } else {
      private _tType = toLower (typeOf _targetObj);
      if (_tType find "lasertargetw" >= 0) then {
        _sideStr = "WEST";
      } else {
        if (_tType find "lasertargete" >= 0) then {
          _sideStr = "EAST";
        } else {
          if (_tType find "lasertargetc" >= 0) then {
            _sideStr = "CIV";
          };
        };
      };
    };

    private _key = if (!isNull _emitter) then {
      format ["van_%1", _emitter call BIS_fnc_netId]
    } else {
      format ["tgt_%1", _targetObj call BIS_fnc_netId]
    };
    _current set [_key, [_emitterId, _sideStr, _code, _srcPos, _tgtPos]];
  } forEach _allTargets;
};

// 3. Emit :LASER:DELETE: for any previously tracked laser that turned off.
private _removedKeys = [];
{
  if !(_x in _current) then {
    _removedKeys pushBack [_x, _y select 0];
  };
} forEach GVAR(trackedLasers);

{
  _x params ["_key", "_laserId"];
  GVAR(trackedLasers) deleteAt _key;
  [":LASER:DELETE:", [_frame, _laserId]] call EFUNC(extension,sendData);
} forEach _removedKeys;

// 4. Emit :LASER:STATE: for newly activated lasers or changed code/position.
{
  private _key = _x;
  _y params ["_emitterId", "_sideStr", "_code", "_srcPos", "_tgtPos"];

  private _existing = GVAR(trackedLasers) getOrDefault [_key, []];
  private _shouldSend = false;
  private _laserId = -1;

  if (_existing isEqualTo []) then {
    _laserId = GVAR(nextLaserId);
    GVAR(nextLaserId) = _laserId + 1;
    _shouldSend = true;
  } else {
    _existing params ["_prevId", "_prevSrc", "_prevTgt", "_prevCode", ["_prevEmitterId", -1], ["_prevSideStr", ""]];
    _laserId = _prevId;
    if (
      _code != _prevCode ||
      {_emitterId != _prevEmitterId} ||
      {_sideStr != _prevSideStr} ||
      {(_tgtPos vectorDistance _prevTgt) >= 1.5} ||
      {(_srcPos vectorDistance _prevSrc) >= 2.0}
    ) then {
      _shouldSend = true;
    };
  };

  if (_shouldSend) then {
    GVAR(trackedLasers) set [_key, [_laserId, +_srcPos, +_tgtPos, _code, _emitterId, _sideStr]];
    [":LASER:STATE:", [
      _frame,
      _laserId,
      _emitterId,
      _sideStr,
      _code,
      format ["%1,%2,%3", (_srcPos select 0) toFixed 2, (_srcPos select 1) toFixed 2, (_srcPos select 2) toFixed 2],
      format ["%1,%2,%3", (_tgtPos select 0) toFixed 2, (_tgtPos select 1) toFixed 2, (_tgtPos select 2) toFixed 2]
    ]] call EFUNC(extension,sendData);
  };
} forEach _current;
