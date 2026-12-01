/*
  Create the map marker for one registered X5 mission.

  In:
    [mission ID]

  Out:
    marker name or ""
*/
if (!isServer) exitWith {""};

params [
    ["_id", "", [""]]
];

if (_id isEqualTo "") exitWith {""};

private _mission = [_id] call X5_fnc_missionGet;
if (isNil "_mission") exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Marker: create rejected, mission not found | %1",
        _id
    ];
    ""
};

private _markers = _mission getOrDefault ["markers", []];
if !(_markers isEqualType []) then {
    _markers = [];
};

private _markerName = format ["X5AI_Mission_%1", _id];
_mission set ["markerEnabled", true];
private _existingMarker = markerShape _markerName;

if (_existingMarker isEqualTo "") then {
    private _position = _mission getOrDefault ["position", [0,0,0]];
    createMarker [_markerName, _position];
    _markerName setMarkerShape "ICON";
    _markerName setMarkerType "mil_warning";
    _markerName setMarkerColor "ColorRed";
    _markerName setMarkerSize [1,1];
};

if !(_markerName in _markers) then {
    _markers pushBack _markerName;
    _mission set ["markers", _markers];
};

_mission set ["markerName", _markerName];
_mission set ["lastUpdate", diag_tickTime];

_markerName
