/*
  Leaves the class-defined unit loadout untouched by default.
  Optional custom array may be passed to override it explicitly.
  No random gear, FirstAidKit, self-heal, temporary NVG or loot logic.
*/
params [
    ["_unit", objNull, [objNull]],
    ["_customLoadout", [], [[]]]
];

if (isNull _unit || {!local _unit}) exitWith {false};

if !(_customLoadout isEqualTo []) then
{
    _unit setUnitLoadout _customLoadout;
};

_unit setVariable ["X5AI_LoadoutApplied", true, true];
true
