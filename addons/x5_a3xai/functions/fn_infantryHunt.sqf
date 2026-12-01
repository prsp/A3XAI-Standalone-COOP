/*
  Updates infantry combat behavior for a detected/lost player.
  Must execute where the group is local.
  [group, target, targetPos, hunting] call X5_fnc_infantryHunt;
*/
params [
    ["_group", grpNull, [grpNull]],
    ["_target", objNull, [objNull]],
    ["_targetPos", [0,0,0], [[]], [2,3]],
    ["_hunting", false, [false]]
];

if (isNull _group) exitWith {false};
if ((count units _group) == 0) exitWith {false};
if ((groupOwner _group) != clientOwner) exitWith {false};

private _isCurrentlyHunting = _group getVariable ["X5AI_Hunting", false];

if (_hunting) then
{
    private _huntPos = if (!isNull _target && {alive _target}) then {getPosATL _target} else {_targetPos};

    if (!_isCurrentlyHunting) then
    {
        while {(count waypoints _group) > 0} do
        {
            deleteWaypoint [_group, 0];
        };

        private _wp = _group addWaypoint [_huntPos, 0];
        _wp setWaypointType "MOVE";
        _wp setWaypointBehaviour "COMBAT";
        _wp setWaypointCombatMode "RED";
        _wp setWaypointSpeed "FULL";
        _wp setWaypointFormation "WEDGE";
        _wp setWaypointCompletionRadius 30;

        _group setVariable ["X5AI_HuntWaypoint", _wp, false];
        _group setVariable ["X5AI_Hunting", true, false];
    }
    else
    {
        private _wp = _group getVariable ["X5AI_HuntWaypoint", []];
        if (_wp isEqualType [] && {(count _wp) >= 2}) then
        {
            _wp setWaypointPosition [_huntPos, 0];
        };
    };

    _group setBehaviour "COMBAT";
    _group setCombatMode "RED";
    _group setSpeedMode "FULL";
}
else
{
    if (_isCurrentlyHunting) then
    {
        private _center = _group getVariable ["X5AI_PatrolCenter", getPosATL leader _group];
        private _radius = _group getVariable ["X5AI_PatrolRadius", 250];

        [_group, _center, _radius] call X5_fnc_infantryPatrolWaypoints;
    };
};

true
