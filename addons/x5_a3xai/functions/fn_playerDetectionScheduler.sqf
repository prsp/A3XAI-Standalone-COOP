/*
  X5 A3XAI Player Detection Scheduler

  Central server-side detection pass for all X5-managed groups.
  It is intentionally separate from spawn/despawn schedulers so detection
  remains responsive even when spawn intervals are long.

  No mission-wide HandleDamage handlers are installed or modified.
*/

if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_PlayerDetectionRunning", false]) exitWith {};
missionNamespace setVariable ["X5AI_PlayerDetectionRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";
private _enabled = getNumber (_settings >> "playerDetectionEnabled");
private _interval = getNumber (_settings >> "playerDetectionCheckInterval");
private _infantryRange = getNumber (_settings >> "playerDetectionRangeInfantry");
private _landRange = getNumber (_settings >> "playerDetectionRangeLand");
private _airRange = getNumber (_settings >> "playerDetectionRangeAir");
private _chance = getNumber (_settings >> "playerDetectionChance");
private _requireLOS = getNumber (_settings >> "playerDetectionRequireLOS");

if (_enabled <= 0) exitWith
{
    missionNamespace setVariable ["X5AI_PlayerDetectionRunning", false];
    diag_log "[X5 A3XAI] Player detection disabled by config.";
};

diag_log format [
    "[X5 A3XAI] Player detection scheduler started | infantry %1m | land %2m | air %3m | interval %4s | chance %5",
    _infantryRange,
    _landRange,
    _airRange,
    _interval,
    _chance
];

while {missionNamespace getVariable ["X5AI_PlayerDetectionRunning", true]} do
{
    private _groups = allGroups select {
        _x getVariable ["X5AI_ManagedGroup", false] &&
        {(count units _x) > 0} &&
        {alive leader _x}
    };

    {
        private _group = _x;
        private _leader = leader _group;
        private _vehicle = vehicle _leader;

        private _range = _infantryRange;
        if (_vehicle isKindOf "Air") then
        {
            _range = _airRange;
        }
        else
        {
            if (_vehicle isKindOf "LandVehicle") then
            {
                _range = _landRange;
            };
        };

        [_group, _range, _chance, _requireLOS] call X5_fnc_playerDetection;

        // Hunt/return-to-patrol behavior is currently for infantry groups only.
        // Land/Air patrols keep their dedicated vehicle waypoint systems.
        if !(_group getVariable ["X5AI_InfantryClasses", []] isEqualTo []) then
        {
            private _target = _group getVariable ["X5AI_TargetPlayer", objNull];
        private _lastPos = _group getVariable ["X5AI_TargetLastPos", getPosATL _leader];
        private _lastSeen = _group getVariable ["X5AI_TargetLastSeen", -1];
        private _memory = getNumber (_settings >> "playerDetectionMemory");
        private _hasLiveTarget = !isNull _target && {alive _target};
        private _hasRecentTarget = _lastSeen >= 0 && {(diag_tickTime - _lastSeen) <= _memory};

        if (_hasLiveTarget || _hasRecentTarget) then
        {
            [_group, _target, _lastPos, true] call X5_fnc_infantryHunt;
        }
            else
            {
                [_group, objNull, _lastPos, false] call X5_fnc_infantryHunt;
            };
        };
    } forEach _groups;

    sleep (1 max _interval);
};

missionNamespace setVariable ["X5AI_PlayerDetectionRunning", false];
diag_log "[X5 A3XAI] Player detection scheduler stopped.";
