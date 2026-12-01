/*
  Deletes only units explicitly marked as owned by this addon.
  If a foreign/non-managed unit remains in the group, do not delete its group.
*/
params [["_group", grpNull, [grpNull]]];

if (!isServer || {isNull _group}) exitWith {false};
_group setVariable ["X5AI_NoRespawn", true, false];

{
    if (_x getVariable ["X5AI_Managed", false]) then
    {
        deleteVehicle _x;
    };
} forEach units _group;

if ((count units _group) isEqualTo 0) then
{
    deleteGroup _group;
}
else
{
    diag_log format ["[X5 A3XAI] Cleanup left non-managed units in group %1; group retained.", _group];
};

true
