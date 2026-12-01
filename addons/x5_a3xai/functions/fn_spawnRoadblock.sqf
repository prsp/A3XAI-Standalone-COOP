/*
  Spawn one X5 AI roadblock.
  In: [centerPosition, roadblockId]
  Out: roadblock group or grpNull
*/
params [
    ["_center", [0,0,0], [[]], [2,3]],
    ["_id", "", [""]],
    ["_missionId", "", [""]]
];

if (!isServer) exitWith {grpNull};
if (_id isEqualTo "") then {_id = format ["RB_%1", floor random 1000000]};

private _settings = configFile >> "X5_A3XAI_Settings";
private _classNames = missionNamespace getVariable ["X5AI_enemyInfantryClasses", []];
private _enemySide = missionNamespace getVariable ["X5AI_enemySide", east];

if (_classNames isEqualTo []) exitWith
{
    diag_log "[X5 A3XAI] Roadblock spawn rejected: no infantry classes.";
    grpNull
};

private _roadRange = getNumber (_settings >> "roadblockRoadSearchRange");
private _roadPos = [_center, [0, getNumber (_settings >> "roadblockSpawnRadius")], [0,360], 0, [2,_roadRange], []] call X5_fnc_shkPosGetPos;

if (_roadPos isEqualTo []) exitWith
{
    if (getNumber (_settings >> "debug") > 0) then {
        diag_log format ["[X5 A3XAI] Roadblock %1: no suitable road found near %2.", _id, _center];
    };
    grpNull
};

if !([_roadPos] call X5_fnc_isSpawnSafe) exitWith {grpNull};

private _nearPlayers = allPlayers select {
    alive _x &&
    {isPlayer _x} &&
    {_x distance2D _roadPos < getNumber (_settings >> "roadblockPlayerExclusion")}
};

if !(_nearPlayers isEqualTo []) exitWith {grpNull};

private _roads = _roadPos nearRoads (_roadRange max 25);
if (_roads isEqualTo []) exitWith {grpNull};

private _road = _roads select 0;
private _roadDir = getDir _road;
if (_roadDir isEqualTo 0 && {count _roads > 1}) then {
    _roadDir = getDir (_roads select 1);
};

private _barrierClasses = getArray (_settings >> "roadblockBarrierClasses");
private _validBarriers = _barrierClasses select {
    _x isEqualType "" &&
    {_x != ""} &&
    {isClass (configFile >> "CfgVehicles" >> _x)}
};

private _objects = [];
private _barrierSpacing = getNumber (_settings >> "roadblockBarrierSpacing");
private _barrierOffset = getNumber (_settings >> "roadblockBarrierOffset");

{
    private _longitudinalOffset = ((_forEachIndex - ((_validBarriers count) - 1) / 2) * _barrierSpacing);
    private _pos = _roadPos getPos [_longitudinalOffset, _roadDir];
    if (_barrierOffset != 0) then {
        _pos = _pos getPos [_barrierOffset, _roadDir + 90];
    };
    _pos set [2, 0];

    private _class = _x;
    private _obj = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
    if (!isNull _obj) then {
        _obj setDir (_roadDir + 90);
        _obj setPosATL _pos;
        _obj setVariable ["X5AI_RoadblockObject", true, true];
        _objects pushBack _obj;
    };
} forEach _validBarriers;

private _centerObj = objNull;
if (getNumber (_settings >> "roadblockUseCenterBarrier") > 0 && {_validBarriers isNotEqualTo []}) then {
    _centerObj = createVehicle [_validBarriers select 0, _roadPos, [], 0, "CAN_COLLIDE"];
    if (!isNull _centerObj) then {
        _centerObj setDir (_roadDir + 90);
        _centerObj setVariable ["X5AI_RoadblockObject", true, true];
        _objects pushBack _centerObj;
    };
};

private _groupSizeMin = getNumber (_settings >> "roadblockMinAI");
private _groupSizeMax = getNumber (_settings >> "roadblockMaxAI");
private _groupSize = _groupSizeMin + floor (random ((_groupSizeMax - _groupSizeMin + 1) max 1));

private _group = [
    _enemySide,
    _classNames,
    _roadPos,
    getNumber (_settings >> "roadblockSpawnUnitRadius"),
    _groupSize
] call X5_fnc_spawnInfantryGroup;

if (isNull _group) exitWith {
    {deleteVehicle _x} forEach _objects;
    grpNull
};

// Roadblocks are lifecycle-managed by the roadblock scheduler, not the
// generic infantry respawn queue.
_group setVariable ["X5AI_NoRespawn", true, false];
_group setVariable ["X5AI_Roadblock", true, true];
_group setVariable ["X5AI_RoadblockId", _id, true];
if (_missionId isNotEqualTo "") then {
    _group setVariable ["X5AI_MissionId", _missionId, true];
};
_group setVariable ["X5AI_RoadblockPosition", _roadPos, false];
_group setVariable ["X5AI_RoadblockObjects", _objects, false];
_group setVariable ["X5AI_RoadblockRoadDir", _roadDir, false];
_group setVariable ["X5AI_RoadblockLastSpawn", diag_tickTime, false];
_group setVariable ["X5AI_RoadblockCenter", _center, false];

private _patrolRadius = getNumber (_settings >> "roadblockPatrolRadius");
[_group, _roadPos, _patrolRadius] call X5_fnc_infantryPatrolWaypoints;

if (getNumber (_settings >> "debug") > 0) then {
    diag_log format [
        "[X5 A3XAI] Roadblock %1 spawned | road %2 | direction %3 | AI %4 | barriers %5",
        _id,
        _roadPos,
        _roadDir,
        count units _group,
        count _objects
    ];
};

_group
