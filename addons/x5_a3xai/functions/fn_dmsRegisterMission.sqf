/*
  Register a built DMS mission.
*/
params [
    ["_mission", createHashMap, [createHashMap]]
];

private _missions = missionNamespace getVariable ["X5AI_DMS_Missions", []];
_missions pushBack _mission;
missionNamespace setVariable ["X5AI_DMS_Missions", _missions];

private _id = _mission getOrDefault ["id", "UNKNOWN"];
private _name = _mission getOrDefault ["name", "DMS Mission"];
private _pos = _mission getOrDefault ["position", [0,0,0]];

if (getNumber (configFile >> "X5_A3XAI_Settings" >> "dmsMissionMarkerEnabled") > 0) then
{
    private _markerName = format ["X5AI_DMS_%1", _id];
    private _marker = createMarker [_markerName, _pos];

    _marker setMarkerType "mil_warning";
    _marker setMarkerColor "ColorRed";
    _marker setMarkerText _name;

    _mission set ["marker", _markerName];
};

diag_log format [
    "[X5 A3XAI] DMS mission registered | ID=%1 | Type=%2 | Position=%3",
    _id,
    _mission getOrDefault ["type", "UNKNOWN"],
    _pos
];

true
