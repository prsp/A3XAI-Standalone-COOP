/*
  Delayed DMS-style mission cleanup.
*/
params [
    ["_mission", createHashMap, [createHashMap]],
    ["_completed", true, [true]]
];

private _settings = configFile >> "X5_A3XAI_Settings";
private _cleanupDelay = getNumber (_settings >> "dmsCompletedMissionCleanupTime");

if (_completed && {getNumber (_settings >> "dmsCompletedMissionCleanup") > 0}) then
{
    sleep _cleanupDelay;
};

private _playerLimit = getNumber (_settings >> "dmsCleanupPlayerNearLimit");

private _objects = [];
_objects append (_mission getOrDefault ["objects", []]);
_objects append (_mission getOrDefault ["vehicles", []]);

{
    if !(isNull _x) then
    {
        if (_playerLimit <= 0 || {((allPlayers select {alive _x}) findIf {_x distance2D _x <= _playerLimit}) < 0}) then
        {
            deleteVehicle _x;
        };
    };
} forEach _objects;

{
    if !(isNull _x) then
    {
        if (_playerLimit <= 0 || {((allPlayers select {alive _x}) findIf {_x distance2D _x <= _x}) < 0}) then
        {
            deleteVehicle _x;
        };
    };
} forEach (_mission getOrDefault ["groups", []]);

private _marker = _mission getOrDefault ["marker", ""];
if !(_marker isEqualTo "") then
{
    deleteMarker _marker;
};
true
