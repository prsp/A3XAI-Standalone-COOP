/*
  Standalone land vehicle patrol spawner.
  Server-only. Creates a vehicle and its config-defined crew, then assigns
  a cyclic road patrol. No Exile calls and no HandleDamage handlers.
*/
params [
    ["_vehicleClass", "", [""]],
    ["_spawnPosition", [0,0,0], [[]], [2,3]],
    ["_patrolRadius", 700, [0]]
];

if (!isServer) exitWith {[grpNull,objNull]};
if (_vehicleClass isEqualTo "") exitWith {[grpNull,objNull]};

private _vehicleConfig = configFile >> "CfgVehicles" >> _vehicleClass;
if (!isClass _vehicleConfig) exitWith
{
    diag_log format ["[X5 A3XAI] Land vehicle patrol rejected: invalid class %1.", _vehicleClass];
    [grpNull,objNull]
};

if ((getNumber (_vehicleConfig >> "scope")) < 1) exitWith {[grpNull,objNull]};
if !(_vehicleClass isKindOf "LandVehicle") exitWith
{
    diag_log format ["[X5 A3XAI] Land vehicle patrol rejected: %1 is not a LandVehicle.", _vehicleClass];
    [grpNull,objNull]
};

private _vehicle = createVehicle [_vehicleClass, _spawnPosition, [], 0, "NONE"];
if (isNull _vehicle) exitWith {[grpNull,objNull]};

_vehicle setDir (random 360);
_vehicle setPosATL _spawnPosition;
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
    _x setVariable ["X5AI_LandVehicleCrew", true, true];
    _x enableFatigue false;

    _x addEventHandler ["Killed", {
        params ["_dead"];
        _dead setVariable ["X5AI_DeathProcessed", true, true];
    }];
} forEach units _group;

_vehicle setVariable ["X5AI_ManagedVehicle", true, true];
_vehicle setVariable ["X5AI_LandPatrol", true, true];
_vehicle setVariable ["X5AI_PatrolGroup", _group, true];
_vehicle setVariable ["X5AI_PatrolRadius", _patrolRadius, true];

_group setVariable ["X5AI_ManagedGroup", true, true];
_group deleteGroupWhenEmpty false;
_group setVariable ["X5AI_VehicleClass", _vehicleClass, false];
_group addEventHandler ["Empty", {
    params ["_emptyGroup"];
    [_emptyGroup] call X5_fnc_queueRespawn;
}];
_group setVariable ["X5AI_LandVehiclePatrol", true, true];
_group setVariable ["X5AI_PatrolVehicle", _vehicle, true];
_group setVariable ["X5AI_SpawnTime", diag_tickTime, false];
_group setVariable ["X5AI_LastSpawnPosition", _spawnPosition, false];

_group setBehaviour "AWARE";
_group setCombatMode "YELLOW";
_group allowFleeing 0;
_group setSpeedMode "LIMITED";

_vehicle allowCrewInImmobile true;
_vehicle setUnloadInCombat [true, false];

private _roads = _spawnPosition nearRoads 100;
if !(_roads isEqualTo []) then
{
    private _road = _roads select 0;
    private _connected = roadsConnectedTo _road;
    if !(_connected isEqualTo []) then
    {
        _vehicle setDir ([_vehicle, _connected select 0] call BIS_fnc_relativeDirTo);
    };
};

for "_i" from 0 to 4 do
{
    private _wpPos = [];
    for "_attempt" from 1 to 10 do
    {
        private _candidate = _spawnPosition getPos [
            150 + random ((_patrolRadius max 200) - 150),
            random 360
        ];
        private _nearRoads = _candidate nearRoads 100;

        if !(_nearRoads isEqualTo []) exitWith
        {
            _wpPos = getPosATL (_nearRoads select 0);
        };
    };

    if (_wpPos isEqualTo []) then {_wpPos = _spawnPosition};

    private _wp = _group addWaypoint [_wpPos, 0];
    _wp setWaypointType "MOVE";
    _wp setWaypointBehaviour "AWARE";
    _wp setWaypointCombatMode "YELLOW";
    _wp setWaypointSpeed "LIMITED";
    _wp setWaypointCompletionRadius 80;
    _wp setWaypointTimeout [5,10,20];
};

private _cycle = _group addWaypoint [_spawnPosition, 0];
_cycle setWaypointType "CYCLE";
_cycle setWaypointCompletionRadius 80;

_group setCurrentWaypoint [_group, 0];

diag_log format [
    "[X5 A3XAI] Spawned land vehicle patrol | %1 | crew %2 | position %3 | radius %4m",
    _vehicleClass,
    count units _group,
    _spawnPosition,
    _patrolRadius
];

[_group,_vehicle]
