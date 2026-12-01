/*
  Cleanup a managed X5 roadblock.
  Removes its AI and only objects explicitly owned by the roadblock.
*/
params [["_group", grpNull, [grpNull]]];

if (!isServer || {isNull _group}) exitWith {false};

_group setVariable ["X5AI_NoRespawn", true, false];

private _objects = _group getVariable ["X5AI_RoadblockObjects", []];
{
    if (!isNull _x && {_x getVariable ["X5AI_RoadblockObject", false]}) then {
        deleteVehicle _x;
    };
} forEach _objects;

[_group] call X5_fnc_cleanupGroup;
true
