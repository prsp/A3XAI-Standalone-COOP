/*
  Remove all map markers tracked by one registered X5 mission.

  In:
    [mission ID]

  Out:
    true
*/
if (!isServer) exitWith {false};

params [
    ["_id", "", [""]]
];

if (_id isEqualTo "") exitWith {false};

private _mission = [_id] call X5_fnc_missionGet;
if (isNil "_mission") exitWith {false};

private _markers = _mission getOrDefault ["markers", []];
if (_markers isEqualType []) then {
    {
        if !(_x isEqualTo "") then {
            deleteMarker _x;
        };
    } forEach _markers;
};

_mission set ["markers", []];
_mission set ["markerName", ""];
_mission set ["markerEnabled", false];
_mission set ["lastUpdate", diag_tickTime];

true
