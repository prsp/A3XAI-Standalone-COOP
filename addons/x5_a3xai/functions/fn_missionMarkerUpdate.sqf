/*
  Update the map marker for one registered X5 mission.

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
if (isNil "_mission") exitWith {""};

private _markerEnabled = _mission getOrDefault ["markerEnabled", true];
if (!_markerEnabled) exitWith {""};

private _markerName = _mission getOrDefault ["markerName", ""];
if (_markerName isEqualTo "") then {
    _markerName = [_id] call X5_fnc_missionMarkerCreate;
};

if (_markerName isEqualTo "") exitWith {""};

private _position = _mission getOrDefault ["position", [0,0,0]];
private _name = _mission getOrDefault ["name", _mission getOrDefault ["type", "Mission"]];
private _state = _mission getOrDefault ["state", "ACTIVE"];
private _unitsRemaining = _mission getOrDefault ["unitsRemaining", 0];

_markerName setMarkerPos _position;

switch (_state) do {
    case "ACTIVE": {
        _markerName setMarkerColor "ColorRed";
        _markerName setMarkerText format [
            "%1 [%2 Units remaining]",
            _name,
            _unitsRemaining
        ];
    };

    case "COMPLETED": {
        _markerName setMarkerColor "ColorGreen";
        _markerName setMarkerText format [
            "%1 [COMPLETED]",
            _name
        ];
    };

    case "TIMED_OUT": {
        _markerName setMarkerColor "ColorOrange";
        _markerName setMarkerText format [
            "%1 [TIMED OUT]",
            _name
        ];
    };

    default {
        _markerName setMarkerText format [
            "%1 [%2]",
            _name,
            _state
        ];
    };
};

_markerName
