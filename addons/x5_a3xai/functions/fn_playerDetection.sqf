/*
  X5 A3XAI Player Detection

  Server-side detection helper:
  [group, optionalRange, optionalChance, optionalRequireLOS] call X5_fnc_playerDetection

  Returns:
    [targetPlayer, visible, distance]
  or:
    [objNull, false, -1]

  Detection model:
  1. Build a live human-player list (Headless Clients excluded).
  2. Filter by 2D distance.
  3. Rank candidates by distance.
  4. Test line of sight from the AI leader to the player's eye position.
  5. Apply configurable detection chance.
  6. Reveal the player to the AI group.
  7. Store target/last-seen data on the managed group.

  This function does not change HandleDamage, revive state, loadouts or
  mission-wide event handlers.
*/

params [
    ["_group", grpNull, [grpNull]],
    ["_range", -1, [0]],
    ["_chance", -1, [0]],
    ["_requireLOS", -1, [0]]
];

if (!isServer) exitWith {[objNull, false, -1]};
if (isNull _group) exitWith {[objNull, false, -1]};
if ((count units _group) isEqualTo 0) exitWith {[objNull, false, -1]};

private _settings = configFile >> "X5_A3XAI_Settings";
private _defaultRange = getNumber (_settings >> "playerDetectionRangeInfantry");
private _defaultChance = getNumber (_settings >> "playerDetectionChance");
private _defaultRequireLOS = getNumber (_settings >> "playerDetectionRequireLOS");
private _maxCandidates = getNumber (_settings >> "playerDetectionMaxCandidates");
private _memory = getNumber (_settings >> "playerDetectionMemory");

if (_range < 0) then {_range = _defaultRange};
if (_chance < 0) then {_chance = _defaultChance};
if (_requireLOS < 0) then {_requireLOS = _defaultRequireLOS};

private _leader = leader _group;
if (isNull _leader || {!alive _leader}) exitWith
{
    _group setVariable ["X5AI_TargetPlayer", objNull, false];
    [objNull, false, -1]
};

private _players = allPlayers select {
    alive _x &&
    {isPlayer _x} &&
    {!(_x isKindOf "HeadlessClient_F")} &&
    {!(_x getVariable ["X5AI_DynamicIgnore", false])}
};

if (_players isEqualTo []) exitWith
{
    _group setVariable ["X5AI_TargetPlayer", objNull, false];
    [objNull, false, -1]
};

// Broad phase: distance only. Keep the candidate set deliberately small.
private _candidates = _players select {
    _leader distance2D _x <= _range
};

if (_candidates isEqualTo []) then
{
    private _lastSeen = _group getVariable ["X5AI_TargetLastSeen", -1];
    if (_lastSeen >= 0 && {(diag_tickTime - _lastSeen) > _memory}) then
    {
        _group setVariable ["X5AI_TargetPlayer", objNull, false];
        _group setVariable ["X5AI_TargetDetected", false, false];
    };
    [objNull, false, -1]
}
else
{
    // Sort by distance explicitly. A plain object sort would sort by
    // object identity rather than spatial proximity.
    private _ranked = _candidates apply {
        [_leader distance2D _x, _x]
    };
    _ranked sort true;
    if ((count _ranked) > _maxCandidates) then
    {
        _ranked resize _maxCandidates;
    };

    private _target = objNull;
    private _targetDistance = -1;
    private _targetVisible = false;

    {
        private _player = _x select 1;
        private _distance = _x select 0;
        private _visible = true;

        if (_requireLOS > 0) then
        {
            _visible = (
                lineIntersectsSurfaces [
                    eyePos _leader,
                    eyePos _player,
                    _leader,
                    _player,
                    true,
                    1
                ]
            ) isEqualTo [];
        };

        // Close-range detection provides a small "proximity/hearing" envelope
        // even when a direct visual check is blocked.
        private _closeRange = getNumber (_settings >> "playerDetectionCloseRange");
        private _closeChance = getNumber (_settings >> "playerDetectionCloseChance");
        private _detectable = _visible;

        if (!_detectable && {_distance <= _closeRange}) then
        {
            _detectable = random 1 <= _closeChance;
        };

        if (_detectable && {random 1 <= _chance}) exitWith
        {
            _target = _player;
            _targetDistance = _distance;
            _targetVisible = _visible;
        };
    } forEach _candidates;

    if (isNull _target) then
    {
        private _lastSeen = _group getVariable ["X5AI_TargetLastSeen", -1];
        if (_lastSeen >= 0 && {(diag_tickTime - _lastSeen) > _memory}) then
        {
            _group setVariable ["X5AI_TargetPlayer", objNull, false];
            _group setVariable ["X5AI_TargetDetected", false, false];
        };
        [objNull, false, -1]
    }
    else
    {
        private _targetPos = getPosATL _target;
        private _knowledgeBefore = _group knowsAbout _target;

        if (_knowledgeBefore < 4) then
        {
            _group reveal [_target, 4];
        };

        _group setVariable ["X5AI_TargetPlayer", _target, false];
        _group setVariable ["X5AI_TargetLastPos", _targetPos, false];
        _group setVariable ["X5AI_TargetLastSeen", diag_tickTime, false];
        _group setVariable ["X5AI_TargetDetected", true, false];
        _group setVariable ["X5AI_TargetVisible", _targetVisible, false];
        _group setVariable ["X5AI_TargetDistance", _targetDistance, false];
        _group setVariable ["X5AI_TargetKnowledge", _group knowsAbout _target, false];

        if (getNumber (_settings >> "debug") > 1) then
        {
            diag_log format [
                "[X5 A3XAI] Player detection: group %1 detected %2 at %3m | LOS %4 | knowledge %5",
                _group,
                name _target,
                round _targetDistance,
                _targetVisible,
                _group knowsAbout _target
            ];
        };

        [_target, _targetVisible, _targetDistance]
    };
};
