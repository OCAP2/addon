/* ----------------------------------------------------------------------------
FILE: fnc_handleMarkers.sqf

FUNCTION: OCAP_recorder_fnc_handleMarkers

Description:
  Used for tracking all markers in the vanilla Arma 3 system.

  This function creates a server-side CBA listener as well as local Event Handlers on the server and all clients. It facilitates marker creation, modification, and deletion that occurs across any machine or on the server.

  Delays are integrated into the system to allow for multi-line scripted marker creations during a mission to reflect correctly in the created marker during playback. These delays are accounted for so that playback reflects the true creation time.

  Due to the nature of locality and single-view playback, markers of the same name which exist in different states on different clients may display odd behavior during playback.

  Marker exclusions as configured in <OCAP_settings_excludeMarkerFromRecord> and <OCAP_settings_excludeMarkerTypeFromRecord> are handled client-side to avoid unnecessary network traffic.
  The server remembers markers skipped by type so their first allowed update can create them in playback.

  This will also wait until the mission proceeds past the briefing screen, then gather all existing markers and send them to the server for entry onto the Editor/Briefing Markers layer during playback.

  Applied during mission event handler application in <OCAP_recorder_fnc_addEventMission>.

Parameters:
  None

Returns:
  Nothing

Examples:
  > call FUNC(handleMarkers);

Public:
  No

Author:
  IndigoFox, Fank
---------------------------------------------------------------------------- */
#include "script_component.hpp"

// VARIABLE: OCAP_recorder_trackedMarkers
// Persistent global variable on server that defines unique marker names currently being tracked.
// Entries are added at marker create events and removed at marker delete events to avoid duplicate processing.
GVAR(trackedMarkers) = []; // Markers which we save into replay
GVAR(trackedMarkerStates) = createHashMap;
// Store the original side and a reference to the creator's current recording ID.
// An empty entry represents a marker with no known creator.
GVAR(deferredMarkerOwners) = createHashMap;

// VARIABLE: OCAP_listener_markers
// Contains handle for <OCAP_handleMarker> CBA event handler.

// CBA Event: OCAP_handleMarker
// Handles marker creation, modification, and deletion events.
EGVAR(listener,markers) = [QGVARMAIN(handleMarker), {

  params["_eventType", "_mrk_name", "_mrk_owner", "_pos", "_type", "_shape", "_size", "_dir", "_brush", "_color", "_alpha", "_text", ["_forceGlobal", false], ["_creationTime", 0], ["_polyline", []]];

  // Deferred markers can outlive a unit or a recording. Keep their side and
  // share an ID reference that the capture loop can fill after deferral.
  if (_eventType in ["DEFERRED", "CREATED"] && {_type in GVAR(excludeMarkerTypeList)}) exitWith {
    if (_mrk_name in GVAR(trackedMarkers)) exitWith {};
    if ((GVAR(deferredMarkerOwners) getOrDefault [_mrk_name, [], true]) isNotEqualTo []) exitWith {};

    private _ownerSide = if (_eventType isEqualTo "DEFERRED") then {_pos param [0, -1]} else {-1};
    private _ownerIdRef = [-1];
    if (!isNull _mrk_owner) then {
      if (_ownerSide isEqualTo -1) then {_ownerSide = str side _mrk_owner};
      _ownerIdRef = _mrk_owner getVariable [QGVAR(deferredMarkerOwnerId), _ownerIdRef];
      private _currentId = if (isNil QGVAR(startTime)) then {-1} else {_mrk_owner getVariable [QGVARMAIN(id), -1]};
      _ownerIdRef set [0, _currentId];
      _mrk_owner setVariable [QGVAR(deferredMarkerOwnerId), _ownerIdRef];
    };
    if (_ownerSide isNotEqualTo -1 || {!isNull _mrk_owner}) then {
      if (_forceGlobal) then {_ownerSide = -1};
      GVAR(deferredMarkerOwners) set [_mrk_name, [_ownerSide, _ownerIdRef]];
    };
  };
  if (_eventType isEqualTo "DELETED") then {
    GVAR(deferredMarkerOwners) deleteAt _mrk_name;
  };
  if (!SHOULDSAVEEVENTS) exitWith {};

  private _revealedByUpdate = _eventType isEqualTo "UPDATED" && {_mrk_name in GVAR(deferredMarkerOwners)} && {!(_type in GVAR(excludeMarkerTypeList))};
  if (_revealedByUpdate) then {
    _eventType = "CREATED";
    if (_polyline isNotEqualTo []) then {_pos = _polyline};
  };

  switch (_eventType) do {

    case "CREATED":{

      if (GVARMAIN(isDebug)) then {
        OCAPEXTLOG(ARR2("MARKER:CREATE: Processing marker data -- ",_mrk_name));
      };

      if (_mrk_name in GVAR(trackedMarkers)) exitWith {
        if (GVARMAIN(isDebug)) then {
          OCAPEXTLOG(ARR3("MARKER:CREATE: Marker",_mrk_name,"already tracked, exiting"));
        };
      };

      if (GVARMAIN(isDebug)) then {
        format["CREATE:MARKER: Valid CREATED process of %1, sending to extension", _mrk_name] SYSCHAT;
        OCAPEXTLOG(ARR3("CREATE:MARKER: Valid CREATED process of",_mrk_name,", sending to extension"));
      };

      if (_type isEqualTo "") then {_type = "mil_dot"};
      GVAR(trackedMarkers) pushBackUnique _mrk_name;

      private _sideOfMarker = -1;
      private _ownerId = -1;
      if (_mrk_name in GVAR(deferredMarkerOwners)) then {
        private _owner = GVAR(deferredMarkerOwners) deleteAt _mrk_name;
        if (_owner isNotEqualTo []) then {
          _sideOfMarker = _owner # 0;
          _ownerId = _owner # 1 # 0;
        };
        _creationTime = 0;
      } else {
        if (!isNull _mrk_owner) then {
          if (!_forceGlobal) then {_sideOfMarker = str side _mrk_owner};
          _ownerId = _mrk_owner getVariable [QGVARMAIN(id), 0];
        };
      };

      // Updates already carry a hex color. Creations carry a config classname.
      private _mrk_color = _color;
      if (!_revealedByUpdate) then {
        private _colorConfig = if (_color == "Default") then {
          configfile >> "CfgMarkers" >> _type >> "color"
        } else {
          configfile >> "CfgMarkerColors" >> _color >> "color"
        };
        _mrk_color = _colorConfig call BIS_fnc_colorConfigToRGBA call bis_fnc_colorRGBtoHTML;
      };

      if (_sideOfMarker in ["EMPTY", "LOGIC", "UNKNOWN"] ||
      ("Projectile#" in _mrk_name) ||
      ("Detonation#" in _mrk_name) ||
      ("Mine#" in _mrk_name) ||
      ("ObjectMarker" in _mrk_name) ||
      ("moduleCoverMap" in _mrk_name)) then {_sideOfMarker = -1};

      private ["_polylinePos"];
      if (count _pos > 3) then {
        _polylinePos = [];
        for [{_i = 0}, {_i < ((count _pos) - 1)}, {_i = _i + 1}] do {
          _polylinePos pushBack [_pos # (_i), _pos # (_i + 1)];
          _i = _i + 1;
        };
        _pos = _polylinePos;
      };

      if (isNil "_dir") then {
        _dir = 0;
      } else {if (_dir isEqualTo "") then {_dir = 0}};

      private _captureFrameNo = GVAR(captureFrameNo);
      if (_creationTime > 0 && _creationTime < time) then {
        private _delta = time - _creationTime;
        if (_delta > GVAR(frameCaptureDelay)) then { // marker was initially created in some frame(s) before
          _captureFrameNo = (floor ((_creationTime - GVAR(startTime)) / GVAR(frameCaptureDelay))) max 1;

          if (GVARMAIN(isDebug)) then {
            private _logParams = (str [GVAR(captureFrameNo), time, _creationTime, _delta, _captureFrameNo]);
            OCAPEXTLOG(ARR2("CREATE:MARKER: adjust frame ",_logParams));
          };
        };
      };

      [":MARKER:CREATE:", [_mrk_name, _dir, _type, _text, _captureFrameNo, -1, _ownerId, _mrk_color, _size, _sideOfMarker, _pos, _shape, _alpha, _brush]] call EFUNC(extension,sendData);

      // Seed state cache for diff tracking on updates
      GVAR(trackedMarkerStates) set [_mrk_name, [_pos, _dir, _alpha, _text, _mrk_color, str _size, _type, _brush, _shape]];
    };

    case "UPDATED":{

      // Keep the last recorded state so a later deletion can still close the marker.
      if (_type in GVAR(excludeMarkerTypeList)) exitWith {};

      if (_mrk_name in GVAR(trackedMarkers)) then {
        if (isNil "_dir") then {_dir = 0};

        private _currentState = [_pos, _dir, _alpha, _text, _color, str _size, _type, _brush, _shape];
        private _lastState = GVAR(trackedMarkerStates) getOrDefault [_mrk_name, []];

        if (_currentState isEqualTo _lastState) exitWith {};

        GVAR(trackedMarkerStates) set [_mrk_name, _currentState];

        [":MARKER:STATE:", [_mrk_name, GVAR(captureFrameNo), _pos, _dir, _alpha, _text, _color, str _size, _type, _brush, _shape]] call EFUNC(extension,sendData);
      };
    };

    case "DELETED":{

      if (_mrk_name in GVAR(trackedMarkers)) then {

        if (GVARMAIN(isDebug)) then {
          format["MARKER:DELETE: Marker %1", _mrk_name] SYSCHAT;
          OCAPEXTLOG(ARR3("MARKER:DELETE: Marker",_mrk_name,"deleted"));
        };

        [":MARKER:DELETE:", [_mrk_name, GVAR(captureFrameNo)]] call EFUNC(extension,sendData);
        GVAR(trackedMarkers) = GVAR(trackedMarkers) - [_mrk_name];
        GVAR(trackedMarkerStates) deleteAt _mrk_name;
      };
    };
  };
}] call CBA_fnc_addEventHandler;





// Pass the server's settings snapshot with the handler install, including for JIP.
[GVAR(excludeMarkerTypeList), {
  GVAR(excludeMarkerTypeList) = _this;
  GVAR(excludeMarkerList) = if (!isNil QEGVAR(settings,excludeMarkerFromRecord)) then {
    parseSimpleArray EGVAR(settings,excludeMarkerFromRecord)
  } else {
    []
  };

  /*
    Event Handler: MarkerCreated
    Description:
      Tracks marker creations. Present on server and all clients. Ignores remotely-owned markers.

      Applies <OCAP_settings_excludeMarkerFromRecord> immediately and <OCAP_settings_excludeMarkerTypeFromRecord> after scripted marker setup.

      If so, sends marker data to <OCAP_handleMarker> on the server for processing.
 */
  addMissionEventHandler["MarkerCreated", {
    params["_marker", "_channelNumber", "_owner", "_local"];

    if (!_local) exitWith {};

    // If the Restrict Markers mod is loaded and enabled, only the server's markers should be recorded
    if (GVAR(restrictMarkersCompat) && !isServer) exitWith {};

    // check for excluded values in marker name. if name contains at least one value, skip sending traffic to server
    // if value is undefined, then skip
    private _isExcluded = false;
    {
      if ((str _marker) find _x >= 0) exitWith {
        _isExcluded = true;
      };
    } forEach GVAR(excludeMarkerList);
    if (_isExcluded) exitWith {};

    // Sample the side before the setup delay, while the creator may still be alive.
    private _ownerSide = if (isNull _owner || {GVAR(excludeMarkerTypeList) isEqualTo []}) then {-1} else {str side _owner};

    [{
      params["_marker", "_owner", "_creationTime", "_ownerSide"];
      // Scripted markers can receive their final type after MarkerCreated fires.
      private _shape = markerShape _marker;
      private _type = markerType _marker;
      if (_shape isEqualTo "") exitWith {};
      if (_type in GVAR(excludeMarkerTypeList)) exitWith {
        // DEFERRED uses the state slot to carry only the original side.
        [QGVARMAIN(handleMarker), ["DEFERRED", _marker, _owner, [_ownerSide], _type]] call CBA_fnc_serverEvent;
      };

      _pos = ATLToASL (markerPos [_marker, true]);
      _size = markerSize _marker;
      _dir = markerDir _marker;
      _brush = markerBrush _marker;
      _color = markerColor _marker;
      _text = markerText _marker;
      _alpha = markerAlpha _marker;
      _polyline = markerPolyline _marker;
      if (count _polyline != 0) then {
        _pos = _polyline;
      };

      [QGVARMAIN(handleMarker), ["CREATED", _marker, _owner, _pos, _type, _shape, _size, _dir, _brush, _color, _alpha, _text, false, _creationTime]] call CBA_fnc_serverEvent;
    }, [_marker, _owner, time, _ownerSide], 2] call CBA_fnc_waitAndExecute;
  }];

  // handle marker moves/updates
  /*
    Event Handler: MarkerUpdated
    Description:
      Tracks marker updates (moves). Present on server and all clients. Ignores remotely-owned markers.

      Applies <OCAP_settings_excludeMarkerFromRecord> and <OCAP_settings_excludeMarkerTypeFromRecord> before sending an update.
  */
  addMissionEventHandler["MarkerUpdated", {
    params["_marker", "_local"];

    if (!_local) exitWith {};

    // If the Restrict Markers mod is loaded and enabled, only the server's markers should be recorded
    if (GVAR(restrictMarkersCompat) && !isServer) exitWith {};

    // check for excluded values in marker name. if name contains at least one value, skip sending traffic to server
    // if value is undefined, then skip
    private _isExcluded = false;
    {
      if ((str _marker) find _x >= 0) exitWith {
        _isExcluded = true;
      };
    } forEach GVAR(excludeMarkerList);
    if (_isExcluded) exitWith {};

    private _type = markerType _marker;
    if (_type in GVAR(excludeMarkerTypeList)) exitWith {};

    private _pos = ATLToASL (markerPos [_marker, true]);
    private _dir = markerDir _marker;
    private _alpha = markerAlpha _marker;
    private _text = markerText _marker;
    private _color = markerColor _marker;
    private _size = markerSize _marker;
    private _brush = markerBrush _marker;
    private _shape = markerShape _marker;

    // Convert color from config name to hex
    private _mrk_color = "";
    if (_color == "Default") then {
      _mrk_color = (configfile >> "CfgMarkers" >> _type >> "color") call BIS_fnc_colorConfigToRGBA call bis_fnc_colorRGBtoHTML;
    } else {
      _mrk_color = (configfile >> "CfgMarkerColors" >> _color >> "color") call BIS_fnc_colorConfigToRGBA call bis_fnc_colorRGBtoHTML;
    };

    private _update = ["UPDATED", _marker, player, _pos, _type, _shape, _size, _dir, _brush, _mrk_color, _alpha, _text];
    // Reveal may need the full polyline for creation. Ordinary updates still use the center.
    if (_shape isEqualTo "POLYLINE" && {GVAR(excludeMarkerTypeList) isNotEqualTo []}) then {
      _update append [false, 0, markerPolyline _marker];
    };
    [QGVARMAIN(handleMarker), _update] call CBA_fnc_serverEvent;
  }];

  // handle marker deletions
  /*
    Event Handler: MarkerDeleted
    Description:
      Tracks marker deletions. Present on server and all clients. Ignores remotely-owned markers.

      References <OCAP_settings_excludeMarkerFromRecord> on each local machine to determine if a marker should be recorded.

      If so, sends marker data to <OCAP_handleMarker> on the server for processing.
  */
  addMissionEventHandler["MarkerDeleted", {
    params["_marker", "_local"];

    if (!_local) exitWith {};

    // If the Restrict Markers mod is loaded and enabled, only the server's markers should be recorded
    if (GVAR(restrictMarkersCompat) && !isServer) exitWith {};

    // check for excluded values in marker name. if name contains at least one value, skip sending traffic to server
    // if value is undefined, then skip
    private _isExcluded = false;
    {
      if ((str _marker) find _x > -1) exitWith {
        _isExcluded = true;
      };
    } forEach GVAR(excludeMarkerList);
    if (_isExcluded) exitWith {};

    [QGVARMAIN(handleMarker), ["DELETED", _marker, player]] call CBA_fnc_serverEvent;
  }];
}] remoteExec["call", 0, true];



// collect all initial markers & add event handlers to clients
[
  {getClientStateNumber > 8 && !isNil QGVAR(startTime)},
  {
    {
      private _marker = _x;

      // check for excluded values in marker name. if name contains at least one value, skip sending traffic to server
      // if value is undefined, then skip
      private _isExcluded = false;
      {
        if ((_marker) find _x >= 0) exitWith {
          _isExcluded = true;
        };
      } forEach GVAR(excludeMarkerList);
      if (_isExcluded) then {continue};

      private _type = markerType _marker;
      if (_type in GVAR(excludeMarkerTypeList)) then {
        if !(_marker in GVAR(trackedMarkers)) then {
          GVAR(deferredMarkerOwners) getOrDefault [_marker, [], true];
        };
        continue;
      };

      // "Started polling starting markers" remoteExec ["hint", 0];
      // get intro object markers
      _pos = ATLToASL (markerPos [_marker, true]);
      _shape = markerShape _marker;
      _size = markerSize _marker;
      _dir = markerDir _marker;
      _brush = markerBrush _marker;
      _color = markerColor _marker;
      _text = markerText _marker;
      _alpha = markerAlpha _marker;
      _polyline = markerPolyline _marker;
      if (count _polyline != 0) then {
        _pos = _polyline;
      };



      if (isNil "_dir") then {
        _dir = 0;
      } else {if (_dir isEqualTo "") then {_dir = 0}};

      _forceGlobal = true;

      // "_eventType", "_mrk_name", "_mrk_owner","_pos", "_type", "_shape", "_size", "_dir", "_brush", "_color", "_alpha", "_text", "_forceGlobal"
      [QGVARMAIN(handleMarker), ["CREATED", _marker, objNull, _pos, _type, _shape, _size, _dir, _brush, _color, _alpha, _text, _forceGlobal]] call CBA_fnc_localEvent;

    } forEach (allMapMarkers select {_x find "_USER_DEFINED" == -1});

    LOG("GETINITIALMARKERS: Successfully parsed init-scripted and editor-placed markers");
    if (GVARMAIN(isDebug)) then {
      "GETINITIALMARKERS: Successfully parsed init-scripted and editor-placed markers" SYSCHAT;
      OCAPEXTLOG(["GETINITIALMARKERS: Successfully parsed init-scripted and editor-placed markers"]);
    };
  }
] call CBA_fnc_waitUntilAndExecute;
