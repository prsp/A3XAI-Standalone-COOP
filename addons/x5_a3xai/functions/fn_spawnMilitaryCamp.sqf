/*
  Spawn one X5 Military Camp mission composition.
  In: [centerPosition, missionId]
  Out: HashMap or objNull

  The camp is a large, self-contained composition:
    - perimeter barriers / fortifications
    - command, patrol and support structures
    - static defense objects
    - vehicles
    - multiple managed infantry groups

  All created groups/objects are returned to the Mission Builder for lifecycle
  ownership. No generic respawn is attached to mission groups.
*/
if (!isServer) exitWith {objNull};

params [
    ["_center", [0,0,0], [[]], [2,3]],
    ["_missionId", "", [""]]
];

if (_missionId isEqualTo "") exitWith {objNull};

private _settings = configFile >> "X5_A3XAI_Settings";
private _classes = missionNamespace getVariable ["X5AI_enemyInfantryClasses", []];
private _side = missionNamespace getVariable ["X5AI_enemySide", east];

if (_classes isEqualTo []) exitWith {
    diag_log format ["[X5 A3XAI] Military Camp %1 rejected: no infantry classes.", _missionId];
    objNull
};

if !([_center] call X5_fnc_isSpawnSafe) exitWith {
    diag_log format ["[X5 A3XAI] Military Camp %1 rejected: unsafe center.", _missionId];
    objNull
};

private _objects = [];
private _vehicles = [];
private _groups = [];

// Helper: create one static composition object and register it.
private _createObject = {
    params ["_class", "_pos", "_dir"];

    if !(_class isEqualType "") exitWith {objNull};
    if (_class isEqualTo "") exitWith {objNull};
    if !(isClass (configFile >> "CfgVehicles" >> _class)) exitWith {objNull};

    private _obj = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
    if (!isNull _obj) then {
        _obj setDir _dir;
        _obj setPosATL [_pos select 0, _pos select 1, 0];
        _obj setVariable ["X5AI_MissionId", _missionId, true];
        _obj setVariable ["X5AI_MilitaryCampObject", true, true];
        _objects pushBack _obj;
    };

    _obj
};

// Helper: spawn a mission-owned infantry group.
private _spawnGroup = {
    params ["_offset", "_radius", "_count"];

    private _spawnPos = _center getPos [_offset select 0, _offset select 1];
    private _dir = _offset select 2;
    private _group = [
        _side,
        _classes,
        _spawnPos,
        _radius,
        _count
    ] call X5_fnc_spawnInfantryGroup;

    if (!isNull _group) then {
        _group setVariable ["X5AI_MissionId", _missionId, true];
        _group setVariable ["X5AI_MilitaryCamp", true, true];
        _group setVariable ["X5AI_NoRespawn", true, false];
        _group setVariable ["X5AI_MissionRole", _offset select 3, true];
        _groups pushBack _group;
    };

    _group
};

// Large perimeter: four sides with staggered H-barriers.
private _perimeterClass = "Land_HBarrierWall6_F";
private _perimeterFallback = "Land_HBarrier_5_F";
private _barrierClass = if (isClass (configFile >> "CfgVehicles" >> _perimeterClass)) then {
    _perimeterClass
} else {
    _perimeterFallback
};

for "_i" from -2 to 2 do {
    [_barrierClass, _center getPos [(_i * 12) + 0, 0] getPos [0, 0], 90] call _createObject;
};

// Explicit perimeter placement to keep geometry predictable.
{
    _x params ["_pos", "_dir"];
    [_barrierClass, _pos, _dir] call _createObject;
} forEach [
    [_center getPos [24, 0], 0],
    [_center getPos [24, 180], 0]
];

// Side walls.
for "_i" from -2 to 2 do {
    private _x = (_i * 12);
    [_barrierClass, _center getPos [24, 90] getPos [abs _x, 0], 90] call _createObject;
};

// Main structures.
private _structureList = [
    ["Land_Cargo_HQ_V1_F", 0, 0, 0],
    ["Land_Cargo_House_V1_F", -18, 10, 90],
    ["Land_Cargo_House_V1_F", 18, 10, 270],
    ["Land_Cargo_Patrol_V1_F", -20, -12, 0],
    ["Land_Cargo_Patrol_V1_F", 20, -12, 180],
    ["Land_Cargo_Tower_V1_F", 0, 22, 180],
    ["Land_BagBunker_Large_F", -12, -18, 0],
    ["Land_BagBunker_Large_F", 12, -18, 180],
    ["Land_BagBunker_Small_F", 0, -20, 0],
    ["CamoNet_OPFOR_F", 0, 5, 0]
];

{
    _x params ["_class", "_dx", "_dy", "_dir"];
    private _pos = [(_center select 0) + _dx, (_center select 1) + _dy, 0];
    [_class, _pos, _dir] call _createObject;
} forEach _structureList;

// Defensive/static positions.
private _defenseClasses = [
    "Land_BagBunker_Small_F",
    "Land_BagBunker_Small_F",
    "Land_HBarrier_5_F",
    "Land_HBarrier_5_F"
];

{
    _x params ["_dx", "_dy", "_dir"];
    private _pos = _center getPos [_dx, 90] getPos [_dy, 0];
    [_defenseClasses select _forEachIndex, _pos, _dir] call _createObject;
} forEach [
    [-28, 0, 90],
    [28, 0, 270],
    [-28, -24, 90],
    [28, -24, 270]
];

// Vehicles: use discovered enemy vehicle classes so the camp follows the map profile.
private _vehicleClasses = missionNamespace getVariable ["X5AI_enemyVehicleClasses", []];
private _vehicleCount = (count _vehicleClasses) min 3;

for "_i" from 0 to (_vehicleCount - 1) do {
    private _vehicleClass = _vehicleClasses select _i;
    if (isClass (configFile >> "CfgVehicles" >> _vehicleClass)) then {
        private _pos = [(_center select 0) - 12 + (_i * 8), (_center select 1) - 8, 0];
        private _vehicle = createVehicle [_vehicleClass, _pos, [], 0, "NONE"];

        if (!isNull _vehicle) then {
            _vehicle setDir (getDir _vehicle);
            createVehicleCrew _vehicle;
            _vehicle setVariable ["X5AI_MissionId", _missionId, true];
            _vehicle setVariable ["X5AI_MilitaryCampVehicle", true, true];
            _vehicles pushBack _vehicle;

            private _crewGroup = group _vehicle;
            if (!isNull _crewGroup) then {
                _crewGroup setVariable ["X5AI_MissionId", _missionId, true];
                _crewGroup setVariable ["X5AI_MilitaryCamp", true, true];
                _crewGroup setVariable ["X5AI_NoRespawn", true, false];
                _groups pushBackUnique _crewGroup;
            };
        };
    };
};

// Three infantry elements: garrison, perimeter patrol and reserve.
[[-14, 12, 90, "GARRISON"], 12, 8] call _spawnGroup;
[[14, -12, 270, "GARRISON"], 12, 8] call _spawnGroup;
[[-24, -6, 90, "PERIMETER"], 20, 6] call _spawnGroup;
[[24, 6, 270, "PERIMETER"], 20, 6] call _spawnGroup;
[[0, -24, 0, "RESERVE"], 15, 6] call _spawnGroup;

if (_groups isEqualTo []) exitWith {
    {deleteVehicle _x} forEach _objects;
    {deleteVehicle _x} forEach _vehicles;
    objNull
};

private _result = createHashMapFromArray [
    ["position", _center],
    ["groups", _groups],
    ["objects", _objects],
    ["vehicles", _vehicles]
];

private _unitCount = 0;
{
    _unitCount = _unitCount + (count units _x);
} forEach _groups;

diag_log format [
    "[X5 A3XAI] Military Camp %1 spawned | groups %2 | units %3 | objects %4 | vehicles %5",
    _missionId,
    count _groups,
    _unitCount,
    count _objects,
    count _vehicles
];

_result
