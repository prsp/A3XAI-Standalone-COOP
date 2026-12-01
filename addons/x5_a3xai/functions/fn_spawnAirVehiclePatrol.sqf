/*
  Standalone air patrol spawner for helicopters and fixed-wing aircraft.
  Server-only. Uses vehicle-configured crew/gunner positions.
  No Exile calls, no HandleDamage handlers.
*/
params [
    ["_vehicleClass", "", [""]],
    ["_spawnPosition", [0,0,200], [[]], [2,3]],
    ["_patrolRadius", 1500, [0]]
];

if (!isServer) exitWith {[grpNull,objNull]};
if (_vehicleClass isEqualTo "") exitWith {[grpNull,objNull]};

private _cfg = configFile >> "CfgVehicles" >> _vehicleClass;
if (!isClass _cfg || {(getNumber (_cfg >> "scope")) < 1} || {!(_vehicleClass isKindOf "Air")}) exitWith
{
    diag_log format ["[X5 A3XAI] Air patrol rejected: invalid/non-Air class %1.", _vehicleClass];
    [grpNull,objNull]
};

private _spawnMode = if (_vehicleClass isKindOf "Plane") then {"FLY"} else {"FLY"};
private _vehicle = createVehicle [_vehicleClass, _spawnPosition, [], 0, _spawnMode];
if (isNull _vehicle) exitWith {[grpNull,objNull]};

_vehicle setPosATL _spawnPosition;
_vehicle setDir (random 360);
_vehicle setFuel 1;
_vehicle setVehicleAmmo 1;
clearWeaponCargoGlobal _vehicle;
clearMagazineCargoGlobal _vehicle;
clearItemCargoGlobal _vehicle;
clearBackpackCargoGlobal _vehicle;

private _crew = createVehicleCrew _vehicle;
private _group = group (driver _vehicle);

if (isNull _group || {(count units _group) isEqualTo 0}) exitWith
{
    deleteVehicle _vehicle;
    [grpNull,objNull]
};

{
    _x setVariable ["X5AI_Managed", true, true];
    _x setVariable ["X5AI_AirVehicleCrew", true, true];
    _x enableFatigue false;
    _x addEventHandler ["Killed", {
        params ["_dead"];
        _dead setVariable ["X5AI_DeathProcessed", true, true];
    }];
} forEach units _group;

_vehicle setVariable ["X5AI_ManagedVehicle", true, true];
_vehicle setVariable ["X5AI_AirPatrol", true, true];
_vehicle setVariable ["X5AI_PatrolGroup", _group, true];
_vehicle setVariable ["X5AI_PatrolRadius", _patrolRadius, true];

_group setVariable ["X5AI_ManagedGroup", true, true];
_group deleteGroupWhenEmpty false;
_group setVariable ["X5AI_VehicleClass", _vehicleClass, false];
_group addEventHandler ["Empty", {
    params ["_emptyGroup"];
    [_emptyGroup] call X5_fnc_queueRespawn;
}];
_group setVariable ["X5AI_AirVehiclePatrol", true, true];
_group setVariable ["X5AI_PatrolVehicle", _vehicle, true];
_group setVariable ["X5AI_SpawnTime", diag_tickTime, false];
_group setVariable ["X5AI_LastSpawnPosition", _spawnPosition, false];

_group setBehaviour "AWARE";
_group setCombatMode "YELLOW";
_group allowFleeing 0;
_group setSpeedMode "FULL";

private _flightHeight = if (_vehicleClass isKindOf "Plane") then {800 + random 400} else {250 + random 150};
_vehicle flyInHeight _flightHeight;

private _wpCount = 4;
for "_i" from 0 to (_wpCount - 1) do
{
    private _angle = (_i * (360 / _wpCount)) + random 35;
    private _distance = 0.55 * _patrolRadius + random (0.45 * _patrolRadius);
    private _wpPos = _spawnPosition getPos [_distance, _angle];

    _wpPos set [2, if (_vehicleClass isKindOf "Plane") then {800 + random 400} else {250 + random 150}];

    private _wp = _group addWaypoint [_wpPos, 0];
    _wp setWaypointType "MOVE";
    _wp setWaypointBehaviour "AWARE";
    _wp setWaypointCombatMode "YELLOW";
    _wp setWaypointSpeed "FULL";
    _wp setWaypointCompletionRadius (if (_vehicleClass isKindOf "Plane") then {250} else {150});
    _wp setWaypointTimeout [2,5,10];
};

private _cycle = _group addWaypoint [_spawnPosition, 0];
_cycle setWaypointType "CYCLE";
_cycle setWaypointCompletionRadius (if (_vehicleClass isKindOf "Plane") then {250} else {150});

_group setCurrentWaypoint [_group, 0];

diag_log format [
    "[X5 A3XAI] Spawned air patrol | %1 | crew %2 | position %3 | radius %4m",
    _vehicleClass,
    count units _group,
    _spawnPosition,
    _patrolRadius
];

[_group,_vehicle]
