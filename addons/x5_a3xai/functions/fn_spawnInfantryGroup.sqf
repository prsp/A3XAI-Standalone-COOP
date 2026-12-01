/*
  Server helper:
  [side, classnames, position, spawnRadius, optionalCount] call X5_fnc_spawnInfantryGroup;
  If optionalCount is -1, one unit is created for each classname.
  If optionalCount is > 0, that many units are created using random valid classnames.
  Does not add HandleDamage.
*/
params [
    ["_side", east, [east, west, resistance, civilian]],
    ["_classNames", [], [[]]],
    ["_position", [0,0,0], [[]], [2,3]],
    ["_radius", 100, [0]],
    ["_count", -1, [0]]
];

if (!isServer) exitWith {grpNull};
if (_classNames isEqualTo []) exitWith {grpNull};
if !([_position] call X5_fnc_isSpawnSafe) exitWith
{
    diag_log format ["[X5 A3XAI] Spawn rejected inside safe marker at %1.", _position];
    grpNull
};

private _valid = _classNames select {
    _x isEqualType "" &&
    {_x != ""} &&
    {isClass (configFile >> "CfgVehicles" >> _x)} &&
    {(getNumber (configFile >> "CfgVehicles" >> _x >> "scope")) >= 1} &&
    {private _weapons = getArray (configFile >> "CfgVehicles" >> _x >> "weapons");
     if (_weapons isEqualTo []) then {_weapons = getArray (configFile >> "CfgVehicles" >> _x >> "respawnWeapons")};
     private _hasFirearm = false;
     {_w = configFile >> "CfgWeapons" >> _x; if (isClass _w && {getNumber (_w >> "type") in [1,2,4]}) exitWith {_hasFirearm = true}} forEach _weapons;
     _hasFirearm}
};

if (_valid isEqualTo []) exitWith
{
    diag_log format ["[X5 A3XAI] No valid unit classnames in request: %1", _classNames];
    grpNull
};

private _group = createGroup [_side, false];
_group deleteGroupWhenEmpty false;
_group setVariable ["X5AI_ManagedGroup", true, true];
_group setVariable ["X5AI_InfantryClasses", _valid, false];
_group setVariable ["X5AI_LastSpawnPosition", _position, false];

private _classesToSpawn = if (_count > 0) then
{
    private _result = [];
    for "_i" from 1 to _count do
    {
        _result pushBack (selectRandom _valid);
    };
    _result
}
else
{
    _valid
};

{
    private _candidate = if (_radius > 0) then {_position getPos [random _radius, random 360]} else {_position};
    private _empty = _candidate findEmptyPosition [0, 8, _x];
    private _spawnPos = if (_empty isEqualTo []) then {_candidate} else {_empty};

    if ([_spawnPos] call X5_fnc_isSpawnSafe) then
    {
        private _unit = _group createUnit [_x, _spawnPos, [], 0, "FORM"];
        if (!isNull _unit) then
        {
            [_unit] call X5_fnc_applyLoadout;
            _unit enableFatigue false;
            _unit setVariable ["X5AI_Managed", true, true];

            // Additive Killed EH only. Never replace the mission revive/damage handlers.
            _unit addEventHandler ["Killed", {
                params ["_dead"];
                _dead setVariable ["X5AI_DeathProcessed", true, true];
            }];
        };
    };
} forEach _classesToSpawn;

if ((count units _group) isEqualTo 0) exitWith {deleteGroup _group; grpNull};
_group setVariable ["X5AI_UnitCount", count units _group, false];
_group setVariable ["X5AI_PatrolCenter", _position, false];
_group setVariable ["X5AI_PatrolRadius", 250, false];
[_group, _position, 250] call X5_fnc_infantryPatrolWaypoints;
_group addEventHandler ["Empty", {
    params ["_emptyGroup"];
    [_emptyGroup] call X5_fnc_queueRespawn;
}];
_group
