/*
  Creates a cyclic patrol for an infantry group.
  [group, centerPosition, radius] call X5_fnc_infantryPatrolWaypoints;
*/
params [
    ["_group", grpNull, [grpNull]],
    ["_center", [0,0,0], [[]], [2,3]],
    ["_radius", 250, [0]]
];

if (isNull _group) exitWith {false};
if ((count units _group) == 0) exitWith {false};
if ((groupOwner _group) != clientOwner) exitWith {false};

while {(count waypoints _group) > 0} do
{
    deleteWaypoint [_group, 0];
};

private _waypointCount = 4;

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
    _wp setWaypointCompletionRadius 25;
};

private _cycle = _group addWaypoint [_center, 0];
_cycle setWaypointType "CYCLE";

_group setVariable ["X5AI_PatrolCenter", _center, false];
_group setVariable ["X5AI_PatrolRadius", _radius, false];
_group setVariable ["X5AI_PatrolActive", true, false];
_group setVariable ["X5AI_Hunting", false, false];

_group setCurrentWaypoint [_group, 0];
true
