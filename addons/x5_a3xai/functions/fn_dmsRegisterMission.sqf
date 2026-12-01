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

if (getNumber (configFile >> "X5_A3XAI_Settings" >> "x5NotificationEnabled") > 0) then
{
    private _grid = mapGridPosition _pos;
    private _showGrid = getNumber (configFile >> "X5_A3XAI_Settings" >> "x5NotificationShowGrid") > 0;
    private _showType = getNumber (configFile >> "X5_A3XAI_Settings" >> "x5NotificationShowType") > 0;

    private _typeText = if (_showType) then
    {
        format ["%1", _mission getOrDefault ["type", "Mission"]]
    }
    else
    {
        "MISSION"
    };

    private _message = if (_showGrid) then
    {
        format ["%1 has appeared. Grid: %2", _name, _grid]
    }
    else
    {
        format ["%1 has appeared.", _name]
    };

    [
        format ["X5 NOTIFICATION | NEW %1", toUpper _typeText],
        _message,
        getNumber (configFile >> "X5_A3XAI_Settings" >> "x5NotificationDuration")
    ] remoteExecCall ["X5_fnc_x5Notification", -2];
};

diag_log format [
    "[X5 A3XAI] DMS mission registered | ID=%1 | Type=%2 | Position=%3",
    _id,
    _mission getOrDefault ["type", "UNKNOWN"],
    _pos
];

true
