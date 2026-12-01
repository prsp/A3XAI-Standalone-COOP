/*
  X5 A3XAI standalone respawn queue.

  Called by the managed group's Empty event handler.
  Captures enough metadata to recreate the group without Exile or mission
  database state.

  Queue record:
    [dueTime, respawnType, data, sourceGroup]

  respawnType:
    INFANTRY_DYNAMIC
    INFANTRY_STATIC
    LAND
    AIR

  No HandleDamage handlers are installed or modified.
*/
params [["_group", grpNull, [grpNull]]];

if (!isServer || {isNull _group}) exitWith {false};
if !(_group getVariable ["X5AI_ManagedGroup", false]) exitWith {false};
if (_group getVariable ["X5AI_NoRespawn", false]) exitWith {false};
if (_group getVariable ["X5AI_RespawnQueued", false]) exitWith {true};

_group setVariable ["X5AI_RespawnQueued", true, false];

private _settings = configFile >> "X5_A3XAI_Settings";
private _type = "";

if (_group getVariable ["X5AI_StaticPatrol", false]) then
{
    _type = "INFANTRY_STATIC";
}
else
{
    if (_group getVariable ["X5AI_LandVehiclePatrol", false]) then
    {
        _type = "LAND";
    }
    else
    {
        if (_group getVariable ["X5AI_AirVehiclePatrol", false]) then
        {
            _type = "AIR";
        }
        else
        {
            _type = "INFANTRY_DYNAMIC";
        };
    };
};

private _delay = 0;
private _data = [];

switch (_type) do
{
    case "INFANTRY_DYNAMIC":
    {
        private _min = getNumber (_settings >> "respawnInfantryMin");
        private _variance = getNumber (_settings >> "respawnInfantryVariance");
        private _classes = _group getVariable ["X5AI_InfantryClasses", []];
        private _count = _group getVariable ["X5AI_UnitCount", count units _group];
        private _lastPos = _group getVariable ["X5AI_LastSpawnPosition", [0,0,0]];
        private _spawnMin = getNumber (_settings >> "infantrySpawnRadiusMin");
        private _spawnMax = getNumber (_settings >> "infantrySpawnRadiusMax");
        private _despawn = getNumber (_settings >> "despawnDistance");

        _delay = _min + random _variance;
        _data = [side _group, _classes, _count, _lastPos, _spawnMin, _spawnMax, _despawn];
    };

    case "INFANTRY_STATIC":
    {
        private _min = getNumber (_settings >> "respawnStaticMin");
        private _variance = getNumber (_settings >> "respawnStaticVariance");
        private _classes = _group getVariable ["X5AI_InfantryClasses", []];
        private _count = _group getVariable ["X5AI_UnitCount", count units _group];
        private _center = _group getVariable ["X5AI_StaticCenter", [0,0,0]];
        private _patrolRadius = _group getVariable ["X5AI_PatrolRadius", 250];
        private _activationRadius = _group getVariable ["X5AI_StaticActivationRadius", 500];

        _delay = _min + random _variance;
        _data = [
            side _group,
            _classes,
            _count,
            _center,
            _patrolRadius,
            _activationRadius,
            _group getVariable ["X5AI_StaticAreaKey", ""],
            _group getVariable ["X5AI_StaticAreaName", ""],
            _group getVariable ["X5AI_StaticAreaType", ""]
        ];
    };

    case "LAND":
    {
        private _min = getNumber (_settings >> "respawnLandMin");
        private _variance = getNumber (_settings >> "respawnLandVariance");
        private _vehicle = _group getVariable ["X5AI_PatrolVehicle", objNull];
        private _class = if (!isNull _vehicle) then {typeOf _vehicle} else {_group getVariable ["X5AI_VehicleClass", ""]};
        private _lastPos = if (!isNull _vehicle) then {getPosATL _vehicle} else {_group getVariable ["X5AI_LastSpawnPosition", [0,0,0]]};
        private _patrolRadius = _group getVariable ["X5AI_PatrolRadius", 800];
        private _spawnMin = getNumber (_settings >> "vehicleSpawnRadiusMin");
        private _spawnMax = getNumber (_settings >> "vehicleSpawnRadiusMax");
        private _despawn = getNumber (_settings >> "despawnDistance");

        _delay = _min + random _variance;
        _data = [_class, _lastPos, _patrolRadius, _spawnMin, _spawnMax, _despawn, _group getVariable ["X5AI_SpawnOwner", objNull]];
    };

    case "AIR":
    {
        private _min = getNumber (_settings >> "respawnAirMin");
        private _variance = getNumber (_settings >> "respawnAirVariance");
        private _vehicle = _group getVariable ["X5AI_PatrolVehicle", objNull];
        private _class = if (!isNull _vehicle) then {typeOf _vehicle} else {_group getVariable ["X5AI_VehicleClass", ""]};
        private _lastPos = if (!isNull _vehicle) then {getPosATL _vehicle} else {_group getVariable ["X5AI_LastSpawnPosition", [0,0,0]]};
        private _patrolRadius = _group getVariable ["X5AI_PatrolRadius", 1800];
        private _spawnMin = getNumber (_settings >> "airSpawnRadiusMin");
        private _spawnMax = getNumber (_settings >> "airSpawnRadiusMax");
        private _despawn = getNumber (_settings >> "airDespawnDistance");

        _delay = _min + random _variance;
        _data = [_class, _lastPos, _patrolRadius, _spawnMin, _spawnMax, _despawn, _group getVariable ["X5AI_SpawnOwner", objNull]];
    };
};

if (_data isEqualTo []) exitWith
{
    _group setVariable ["X5AI_RespawnQueued", false, false];
    false
};

private _queue = missionNamespace getVariable ["X5AI_RespawnQueue", []];
_queue pushBack [diag_tickTime + _delay, _type, _data, _group];
missionNamespace setVariable ["X5AI_RespawnQueue", _queue];

if (getNumber (_settings >> "debug") > 0) then
{
    diag_log format [
        "[X5 A3XAI] Queued %1 respawn for group %2 in %3s.",
        _type,
        _group,
        round _delay
    ];
};

true
