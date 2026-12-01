/*
  Creates a cyclic infantry patrol around a fixed area center.
  [group, centerPosition, radius] call X5_fnc_staticPatrolWaypoints;
*/

params [
    ["_group", grpNull, [grpNull]],
    ["_center", [0,0,0], [[]], [2,3]],
    ["_radius", 200, [0]]
];

if (isNull _group) exitWith {false};
if ((count units _group) == 0) exitWith {false};

while {(count waypoints _group) > 0} do
{
    deleteWaypoint [_group, 0];
};

private _waypointCount = 5;

for "_i" from 0 to (_waypointCount - 1) do
{
    private _pos = _center getPos [
        _radius * (0.35 + random 0.65),
        random 360
    ];

    if (surfaceIsWater _pos) then
    {
        _pos = _center;
    };

    private _wp = _group addWaypoint [_pos, 0];
    _wp setWaypointType "MOVE";
    _wp setWaypointBehaviour "SAFE";
    _wp setWaypointCombatMode "YELLOW";
    _wp setWaypointSpeed "LIMITED";
    _wp setWaypointFormation "WEDGE";
    _wp setWaypointCompletionRadius 30;
};

private _cycle = _group addWaypoint [_center, 0];
_cycle setWaypointType "CYCLE";

_group setCurrentWaypoint [_group, 0];
true
