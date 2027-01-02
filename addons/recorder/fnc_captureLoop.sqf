/* ----------------------------------------------------------------------------
FILE: fnc_captureLoop.sqf

FUNCTION: OCAP_recorder_fnc_captureLoop

Description:

  This function is run unscheduled and creates a CBA PerFrameHandler object, a logic object which executes code every specified interval (<OCAP_settings_frameCaptureDelay>) while a condition (<SHOULDSAVEEVENTS>) is true.

  Iterates through units and vehicles, declares they exist, and conditionally sends their information to the extension to populate recording data.

  This is the core processing loop that determines when new units enter the world, all the details about them, classifies which to exclude, and determines their health/life status. It has both unit and vehicle tracking.

Parameters:
  None

Returns:
  Nothing

Examples:
  >  call FUNC(captureLoop);

Public:
  No

Author:
  Dell, Zealot, IndigoFox, Fank
---------------------------------------------------------------------------- */

#include "script_component.hpp"

if (!isNil QGVAR(PFHObject)) then {
  [GVAR(PFHObject)] call CBA_fnc_deletePerFrameHandlerObject;
  GVAR(PFHObject) = nil;
};
if (!isNil QGVAR(serverFpsPFH)) then {
  [GVAR(serverFpsPFH)] call CBA_fnc_removePerFrameHandler;
  GVAR(serverFpsPFH) = nil;
};
if (!isNil QGVAR(weatherPFH)) then {
  [GVAR(weatherPFH)] call CBA_fnc_removePerFrameHandler;
  GVAR(weatherPFH) = nil;
};
if (!isNil QGVAR(structuresPFH)) then {
  [GVAR(structuresPFH)] call CBA_fnc_removePerFrameHandler;
  GVAR(structuresPFH) = nil;
};
if (isNil QGVAR(startTime)) then {
  GVAR(startTime) = time;
  publicVariable QGVAR(startTime);
  OCAPEXTLOG(ARR3(__FILE__,QGVAR(recording) + " started, time:",GVAR(startTime)));
  LOG(ARR3(__FILE__,QGVAR(recording) + " started, time:",GVAR(startTime)));
};

GVAR(trackedVehicles) = createHashMap;
GVAR(trackedUnits) = createHashMap;
GVAR(trackedStructures) = createHashMap;
GVAR(trackedStructureKeys) = createHashMap;
GVAR(trackedStructureIdToKey) = createHashMap;
GVAR(nextStructureId) = 1;
GVAR(trackedLasers) = createHashMap;
GVAR(nextLaserId) = 1;

// Pre-compute frame intervals that depend on frameCaptureDelay (constant for the mission)
// Must be GVARs, not private — PFH code runs in a different scope.
GVAR(ticketInterval) = round (30 / GVAR(frameCaptureDelay));
GVAR(diaryInterval) = round (320 / GVAR(frameCaptureDelay));

GVAR(recordServerFps) = {
  if !(SHOULDSAVEEVENTS) exitWith {};
  if !(EGVAR(settings,trackServerFps)) exitWith {};
  [":EVENT:GENERAL:", [
    // The PFH fires once before the capture loop has produced a frame, and a
    // sample stamped -1 is invisible to a frame-scoped lookup in the web UI.
    GVAR(captureFrameNo) max 0,
    "serverFps",
    [createHashMapFromArray [["fps", diag_fps]]] call FUNC(encodeJSON)
  ]] call EFUNC(extension,sendData);
};
GVAR(serverFpsPFH) = [GVAR(recordServerFps), 10] call CBA_fnc_addPerFrameHandler;
GVAR(weatherPFH) = [{ call FUNC(recordWeather) }, 60] call CBA_fnc_addPerFrameHandler;
// Initial scan runs explicitly on captureFrameNo == 1 below; skip the immediate frame-0 PFH tick.
GVAR(structuresPFH) = [{ if (GVAR(captureFrameNo) > 1) then { call FUNC(getStaticObjects) }; }, 15] call CBA_fnc_addPerFrameHandler;

// Variable: OCAP_PFHObject
// The CBA PerFrameHandler object that is created and used to run the capture loop.
GVAR(PFHObject) = [
  {
    private _loopStart = diag_tickTime;

    // Increment BEFORE processing so frames start at 1, not 0.
    // Frame 0 is reserved as sentinel for "not yet recording" (see fnc_init.sqf).
    GVAR(captureFrameNo) = GVAR(captureFrameNo) + 1;
    publicVariable QGVAR(captureFrameNo);

    // Long enough to save: if the game now moves on without a save, e.g. after
    // #missions, the extension keeps the recording (see OCAP_extension_fnc_newMission).
    if (
      !(missionNamespace getVariable [QEGVAR(extension,recordingKept), true]) &&
      {(GVAR(captureFrameNo) * GVAR(frameCaptureDelay)) / 60 >= GVAR(minMissionTime)}
    ) then {
      EGVAR(extension,recordingKept) = true;
      [":MISSION:KEEP:", []] call EFUNC(extension,sendData);
    };

    // Stamp TFAR and ACRE range settings on the first recorded frame so
    // playback can reuse the mission's values instead of only the baked defaults.
    if (GVAR(captureFrameNo) == 1) then {
      call FUNC(recordRadioPropagation);
    };

    // Capture immediately so the Stats panel and 3D view have values from the start.
    // The dedicated CBA PFHs record subsequent FPS / weather / structure deltas.
    if (GVAR(captureFrameNo) == 1) then {
      call GVAR(recordServerFps);
      call FUNC(recordWeather);
      call FUNC(getStaticObjects);
    };

    if (GVAR(captureFrameNo) == 10 || (GVAR(captureFrameNo) > 10 && EGVAR(settings,trackTimes) && GVAR(captureFrameNo) % EGVAR(settings,trackTimeInterval) == 0)) then {
      [] call FUNC(updateTime);
    };

    // every 15 frames of recording check respawn ticket state of each of three sides
    if (GVAR(captureFrameNo) % GVAR(ticketInterval) == 0 && EGVAR(settings,trackTickets)) then {
      private _scores = [];
      {
        _scores pushBack ([_x] call BIS_fnc_respawnTickets);
      } forEach [missionNamespace, east, west, independent];
      [QGVARMAIN(customEvent), ["respawnTickets", _scores]] call CBA_fnc_localEvent;
    };

    // update diary record every ~320 seconds
    if (GVAR(captureFrameNo) % GVAR(diaryInterval) == 0) then {
      publicVariable QGVAR(captureFrameNo);
      {
        player createDiaryRecord [
          "OCAPInfo",
          [
            "Status",
            ("<font color='#CCCCCC'>Capture frame: " + str (missionNamespace getVariable [QGVAR(captureFrameNo), "[not yet received]"]) + "</font>")
          ]
        ];
      } remoteExec ["call", 0, false];
    };

    {
      private _justInitialized = false;
      if !(_x getVariable [QGVARMAIN(isInitialized), false]) then {
        if (_x isKindOf "Logic") exitWith {
          _x setVariable [QGVARMAIN(exclude), true, true];
          _x setVariable [QGVARMAIN(isInitialized), true, true];
        };
        // Check pre-set OCAP_main_exclude variable for per-object exclusion via editor init field
        if (_x getVariable [QGVARMAIN(exclude), false]) exitWith {
          _x setVariable [QGVARMAIN(isInitialized), true, true];
        };
        // Check vehicleVarName against centralized exclude list
        if (GVAR(excludeVarNameList) isNotEqualTo [] && {toLower (vehicleVarName _x) in GVAR(excludeVarNameList)}) exitWith {
          _x setVariable [QGVARMAIN(exclude), true, true];
          _x setVariable [QGVARMAIN(isInitialized), true, true];
        };
        _x setVariable [QGVARMAIN(id), GVAR(nextId), true];
        private _markerOwnerId = _x getVariable QGVAR(deferredMarkerOwnerId);
        if (!isNil "_markerOwnerId") then {_markerOwnerId set [0, GVAR(nextId)]};
        private _newUnit = [
          GVAR(captureFrameNo), //1
          GVAR(nextId), //2
          name _x, //3
          groupID (group _x), //4
          str side group _x, //5
          BOOL(isPlayer _x), //6
          roleDescription _x, // 7
          typeOf _x, // 8 classname
          [configOf _x] call BIS_fnc_displayName, // 9 type displayname
          if (isPlayer _x) then {getPlayerUID _x} else {""}, // 10 player uid
          [squadParams _x] call CBA_fnc_encodeJSON // 11 squad params
        ];
        _x setVariable [QGVARMAIN(newUnitData), _newUnit];

        [
          {missionNamespace getVariable [QEGVAR(extension,sessionReady), false]},
          {[":SOLDIER:CREATE:", _this] call EFUNC(extension,sendData);},
          _newUnit,
          30
        ] call CBA_fnc_waitUntilAndExecute;

        [_x] spawn FUNC(addUnitEventHandlers);
        GVAR(nextId) = GVAR(nextId) + 1;
        _x setVariable [QGVARMAIN(isInitialized), true, true];
        GVAR(trackedUnits) set [_x getVariable [QGVARMAIN(id), -1], _x];
        _justInitialized = true;
      };
      // Re-include units that have become player-controlled again (e.g., reconnected players)
      private _isExcluded = _x getVariable [QGVARMAIN(exclude), false];
      // Only units that were actually recorded (have an ID) may be re-included, otherwise
      // an intentionally excluded playable unit would be reported without ever being created.
      if (_isExcluded && {isPlayer _x} && {(_x getVariable [QGVARMAIN(id), -1]) > -1}) then {
        _x setVariable [QGVARMAIN(exclude), false];
        _isExcluded = false;
      };
      if (!_justInitialized && {!_isExcluded}) then {
        private _unitRole = _x getVariable [QGVARMAIN(unitType), ""];
        private _weapons = [primaryWeapon _x, secondaryWeapon _x];
        if (_weapons isNotEqualTo (_x getVariable [QGVAR(lastWeapons), []]) || _unitRole == "") then {
          _unitRole = [_x] call FUNC(getUnitType);
          _x setVariable [QGVARMAIN(unitType), _unitRole];
          _x setVariable [QGVAR(lastWeapons), _weapons];
        };

        private _lifeState = 0;
        if (alive _x) then {
          if (EGVAR(settings,preferACEUnconscious) && GVAR(hasACEIsAwake)) then {
            _lifeState = if ([_x] call ace_common_fnc_isAwake) then {1} else {2};
          } else {
            _lifeState = if (lifeState _x isEqualTo "INCAPACITATED") then {2} else {1};
          };
        };

        _pos = getPosASL _x;
        private _unitGroup = group _x;

        private _scores = getPlayerScores _x;
        private _scoresStr = _x getVariable [QGVAR(lastScoresStr), ""];
        if (_scores isNotEqualTo (_x getVariable [QGVAR(lastScores), []])) then {
          _scoresStr = _scores joinString ",";
          _x setVariable [QGVAR(lastScores), _scores];
          _x setVariable [QGVAR(lastScoresStr), _scoresStr];
        };

        private _parent = objectParent _x;
        private _unitData = [
          (_x getVariable QGVARMAIN(id)), //1
          _pos, //2
          round getDir _x, //3
          _lifeState, //4
          BOOL((vehicle _x) isNotEqualTo _x),  //5
          if (alive _x) then {name _x} else {""}, //6
          BOOL(isPlayer _x), //7
          _unitRole, //8
          0, // frame placeholder for comparison (set before sending) 9
          if (GVAR(hasACEStableVitals)) then {BOOL([_x] call ace_medical_status_fnc_hasStableVitals)} else {true}, // 10
          if (GVAR(hasACEIsBeingDragged)) then {BOOL([_x] call ace_medical_status_fnc_isBeingDragged)} else {false}, // 11
          _scoresStr, // scores 12
          _x call CBA_fnc_vehicleRole, // vehicle role 13
          if (!isNull _parent) then {_parent getVariable [QGVARMAIN(id), -1]} else {-1}, // 14
          stance _x, // 15
          groupID _unitGroup, // 16 group name (dynamic)
          str side _unitGroup // 17 side (dynamic)
        ];

        if (_x getVariable [QGVARMAIN(unitData), []] isNotEqualTo _unitData) then {
          _x setVariable [QGVARMAIN(unitData), +_unitData];
          _unitData set [8, GVAR(captureFrameNo)];
          [":SOLDIER:STATE:", _unitData] call EFUNC(extension,sendData);
        };
      };
    } forEach (allUnits + allDeadMen);

    // Detect disappeared units (deleted/garbage-collected) and report removal
    private _toRemoveUnits = [];
    {
      if (isNull _y) then {
        [":SOLDIER:DELETE:", [
          _x,
          GVAR(captureFrameNo)
        ]] call EFUNC(extension,sendData);
        _toRemoveUnits pushBack _x;
      };
    } forEach GVAR(trackedUnits);
    { GVAR(trackedUnits) deleteAt _x } forEach _toRemoveUnits;

    {
      private _justInitialized = false;
      if !(_x getVariable [QGVARMAIN(isInitialized), false]) then {
        // Check pre-set OCAP_main_exclude variable for per-object exclusion via editor init field
        if (_x getVariable [QGVARMAIN(exclude), false]) exitWith {
          _x setVariable [QGVARMAIN(isInitialized), true, true];
        };
        // Check vehicleVarName against centralized exclude list
        if (GVAR(excludeVarNameList) isNotEqualTo [] && {toLower (vehicleVarName _x) in GVAR(excludeVarNameList)}) exitWith {
          _x setVariable [QGVARMAIN(exclude), true, true];
          _x setVariable [QGVARMAIN(isInitialized), true, true];
        };
        _vehType = typeOf _x;
        _class = _vehType call FUNC(getClass);
        private _vic = _x;
        private _toExcludeKind = false;
        private _kindList = GVAR(excludeKindList);
        if (_kindList isNotEqualTo []) then {
          {
            if (_vic isKindOf _x) exitWith {
              _toExcludeKind = true;
            };
          } forEach _kindList;
        };
        private _toExcludeClass = false;
        private _classList = GVAR(excludeClassList);
        if (_classList isNotEqualTo []) then {
          {
            if (typeOf _vic == _x) exitWith {
              _toExcludeClass = true;
            };
          } forEach _classList;
        };
        if ((_class isEqualTo "unknown") || _toExcludeKind || _toExcludeClass) exitWith {
          LOG(ARR2("WARNING: vehicle is defined as 'unknown' or exclude:",_vehType));
          _x setVariable [QGVARMAIN(isInitialized), true, true];
          _x setVariable [QGVARMAIN(exclude), true, true];
        };

        _x setVariable [QGVARMAIN(id), GVAR(nextId), true];
        private _markerOwnerId = _x getVariable QGVAR(deferredMarkerOwnerId);
        if (!isNil "_markerOwnerId") then {_markerOwnerId set [0, GVAR(nextId)]};

        private _newVehicleData = [
          GVAR(captureFrameNo), //1
          GVAR(nextId), //2
          _class, //3
          getText (configFile >> "CfgVehicles" >> _vehType >> "displayName"), //4
          typeOf _x, //5
          format ["%1", [_x] call BIS_fnc_getVehicleCustomization], //6
          str side _x //7
        ];
        _x setVariable [QGVARMAIN(newVehicleData), _newVehicleData];

        [
          {missionNamespace getVariable [QEGVAR(extension,sessionReady), false]},
          {[":VEHICLE:CREATE:", _this] call EFUNC(extension,sendData);},
          _newVehicleData,
          30
        ] call CBA_fnc_waitUntilAndExecute;
        [_x] spawn FUNC(addUnitEventHandlers);
        GVAR(nextId) = GVAR(nextId) + 1;
        _x setVariable [QGVARMAIN(vehicleClass), _class];
        _x setVariable [QGVARMAIN(hasTurret), (_x weaponsTurret [0]) isNotEqualTo []];
        _x setVariable [QGVARMAIN(isInitialized), true, true];
        _justInitialized = true;
      };
      if (!_justInitialized && {!(_x getVariable [QGVARMAIN(exclude), false])}) then {
        private _crew = [];
        {
          if (_x getVariable [QGVARMAIN(isInitialized), false]) then {
            _crew pushBack (_x getVariable QGVARMAIN(id));
          };
        } forEach (crew _x);
        _pos = getPosASL _x;

        private _turretAz = 0;
        private _turretEl = 0;
        if (_x getVariable [QGVARMAIN(hasTurret), false]) then {
          private _turretResult = [_x, [0], true] call CBA_fnc_turretDir;
          _turretAz = _turretResult select 0;
          _turretEl = _turretResult select 1;
        };
        private _vehicleData = [
          (_x getVariable QGVARMAIN(id)), //1
          _pos, //2
          round getDir _x, //3
          BOOL(alive _x), //4
          _crew, //5
          0, // frame placeholder for comparison (set before sending) 6
          fuel _x, // 7
          damage _x, // 8
          isEngineOn _x, // 9
          (locked _x) >= 2, // 10
          side _x, // 11
          vectorDir _x, // 12
          vectorUp _x, // 13
          _turretAz, // 14
          _turretEl // 15
        ];

        private _ocapId = _vehicleData select 0;

        // Stop tracking parachutes/ejection seats that are empty or dead
        if ((_x getVariable [QGVARMAIN(vehicleClass), ""]) isEqualTo "parachute" && {!((alive _x) && {_crew isNotEqualTo []})}) then {
          _vehicleData set [3, 0];
          _vehicleData set [5, GVAR(captureFrameNo)];
          [":VEHICLE:STATE:", _vehicleData] call EFUNC(extension,sendData);
          _x setVariable [QGVARMAIN(exclude), true, true];
          GVAR(trackedVehicles) deleteAt _ocapId;
        } else {
          if (_x getVariable [QGVARMAIN(vehicleData), []] isNotEqualTo _vehicleData) then {
            _x setVariable [QGVARMAIN(vehicleData), +_vehicleData];
            _vehicleData set [5, GVAR(captureFrameNo)];
            [":VEHICLE:STATE:", _vehicleData] call EFUNC(extension,sendData);
            GVAR(trackedVehicles) set [_ocapId, [_x, _pos, round getDir _x, side _x, vectorDir _x, vectorUp _x]];
          };
        };
      };
    } forEach vehicles;

    // Detect disappeared vehicles (deleted/garbage-collected) and send final dead state
    private _toRemove = [];
    {
      (GVAR(trackedVehicles) get _x) params ["_obj", "_lastPos", "_lastDir", "_lastSide", "_lastVectorDir", "_lastVectorUp"];
      if (isNull _obj) then {
        [":VEHICLE:STATE:", [
          _x, _lastPos, _lastDir, 0, [], GVAR(captureFrameNo),
          0, 1, false, false, _lastSide, _lastVectorDir, _lastVectorUp, 0, 0
        ]] call EFUNC(extension,sendData);
        [":VEHICLE:DELETE:", [
          _x,
          GVAR(captureFrameNo)
        ]] call EFUNC(extension,sendData);
        _toRemove pushBack _x;
      };
    } forEach (keys GVAR(trackedVehicles));
    { GVAR(trackedVehicles) deleteAt _x } forEach _toRemove;

    call FUNC(trackZeus);

    // Capture active laser designators after unit/vehicle loops so all entities
    // on this frame already have OCAP_main_id assigned and create events queued.
    call FUNC(captureLasers);

    if (GVARMAIN(isDebug)) then {
      private _logStr = format["Frame %1 processed in %2ms", GVAR(captureFrameNo), diag_tickTime - _loopStart];
      OCAPEXTLOG([_logStr]);
      _logStr SYSCHAT;
    };

  },
  GVAR(frameCaptureDelay), // delay
  [], // args
  {}, // code, executed when added
  {}, // code, executed when removed
  {SHOULDSAVEEVENTS}, // if true, execute PFH cycle
  {false} // if true, delete object
] call CBA_fnc_createPerFrameHandlerObject;
