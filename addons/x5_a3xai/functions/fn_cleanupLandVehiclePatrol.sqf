/*
  Cleanup helper for X5 managed land vehicle patrols.
  Deletes only vehicles/crew created by the X5 land patrol system.
*/
params [["_group", grpNull, [grpNull]]];

if (!isServer) exitWith {};
_group setVariable ["X5AI_NoRespawn", true, false];

private _vehicle = _group getVariable ["X5AI_PatrolVehicle", objNull];

if (!isNull _vehicle) then
{
    _vehicle setVariable ["X5AI_ManagedVehicle", false, true];
    deleteVehicle _vehicle;
};

{
    if (_x getVariable ["X5AI_Managed", false]) then
    {
        deleteVehicle _x;
    };
} forEach units _group;

if ((count units _group) isEqualTo 0) then
{
    deleteGroup _group;
};
