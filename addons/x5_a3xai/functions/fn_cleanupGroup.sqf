/*
  Deletes only units explicitly marked as owned by this addon.
*/
params [["_group", grpNull, [grpNull]]];

if (!isServer || {isNull _group}) exitWith {false};

{
    if (_x getVariable ["X5AI_Managed", false]) then {deleteVehicle _x;};
} forEach units _group;

deleteGroup _group;
true
