/*
  Retains the loadout defined by the unit's CfgVehicles classname.
  No random gear, FirstAidKit, self-heal, temporary NVG or loot logic.
  Deliberately does not touch any event handlers.
*/
params [
    ["_unit", objNull, [objNull]],
    ["_customLoadout", [], [[]]]
];

if (isNull _unit || {!local _unit}) exitWith {false};

if !(_customLoadout isEqualTo []) then
{
    _unit setUnitLoadout _customLoadout;
}
else
{
    private _classLoadout = getUnitLoadout _unit;
    _unit setUnitLoadout _classLoadout;
};

_unit setVariable ["X5AI_LoadoutApplied", true, true];
true
