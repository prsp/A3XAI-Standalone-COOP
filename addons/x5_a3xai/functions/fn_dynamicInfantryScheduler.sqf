/*
  Dynamic infantry scheduler.
  Server-only. Spawns managed infantry groups around active human players
  and despawns those groups when they are too far from every player.
*/

if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_DynamicInfantryRunning", false]) exitWith {};
missionNamespace setVariable ["X5AI_DynamicInfantryRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";

private _enabled = getNumber (_settings >> "dynamicSpawnsEnabled");
private _minPlayers = getNumber (_settings >> "minPlayersForSpawn");
private _checkInterval = getNumber (_settings >> "spawnCheckInterval");
private _spawnMin = getNumber (_settings >> "infantrySpawnRadiusMin");
private _spawnMax = getNumber (_settings >> "infantrySpawnRadiusMax");
private _despawnDistance = getNumber (_settings >> "despawnDistance");
private _maxGroupsPerPlayer = getNumber (_settings >> "maxInfantryGroupsPerPlayer");
private _minAI = getNumber (_settings >> "dynamicInfantryMinAI");
private _maxAI = getNumber (_settings >> "dynamicInfantryMaxAI");
private _classNames = missionNamespace getVariable ["X5AI_enemyInfantryClasses", []];
private _enemySide = missionNamespace getVariable ["X5AI_enemySide", east];

if (_enabled <= 0) exitWith
{
    missionNamespace setVariable ["X5AI_DynamicInfantryRunning", false];
    diag_log "[X5 A3XAI] Dynamic infantry spawning disabled by config.";
};

if (_classNames isEqualTo []) exitWith
{
    missionNamespace setVariable ["X5AI_DynamicInfantryRunning", false];
    diag_log "[X5 A3XAI] Dynamic infantry spawning disabled: no infantry classes configured.";
};

diag_log format [
    "[X5 A3XAI] Dynamic infantry scheduler started | radius %1-%2m | squad size %3-%4 | max groups/player %5 | interval %6s",
    _spawnMin, _spawnMax, _minAI, _maxAI, _maxGroupsPerPlayer, _checkInterval
];

while {missionNamespace getVariable ["X5AI_DynamicInfantryRunning", true]} do
{
    private _humanPlayers = allPlayers select {
        alive _x &&
        {isPlayer _x} &&
        {!(_x getVariable ["X5AI_DynamicIgnore", false])}
    };

    // Despawn managed groups that are no longer close to any active player.
    {
        private _group = _x;

        if ((count units _group) > 0) then
        {
            private _groupPos = getPosATL (leader _group);
            private _isMissionGroup = _group getVariable ["X5AI_MissionId", ""] != "";
            private _nearPlayer = _humanPlayers findIf {_x distance2D _groupPos <= _despawnDistance};

            // DMS mission groups are owned by the mission lifecycle, not the
            // generic dynamic infantry despawn system.
            if (!_isMissionGroup && {_nearPlayer < 0}) then
            {
                [_group] call X5_fnc_cleanupGroup;
            };
        }
        else
        {
            // Empty managed groups are handled by X5_fnc_queueRespawn.
            // Do not delete them here or the respawn record can be lost.
        };
    } forEach (allGroups select {_x getVariable ["X5AI_ManagedGroup", false]});

    if ((count _humanPlayers) >= _minPlayers) then
    {
        {
            private _player = _x;
            private _activeGroups = allGroups select {
                _x getVariable ["X5AI_ManagedGroup", false] &&
                {_x getVariable ["X5AI_SpawnOwner", objNull] isEqualTo _player} &&
                {(count units _x) > 0 || {_x getVariable ["X5AI_RespawnQueued", false]}}
            };

            if ((count _activeGroups) < _maxGroupsPerPlayer) then
            {
                private _spawnPosition = [];

                for "_attempt" from 1 to 12 do
                {
                    private _distance = _spawnMin + random (_spawnMax - _spawnMin);
                    private _angle = random 360;
                    private _candidate = (getPosATL _player) getPos [_distance, _angle];

                    if (
                        !surfaceIsWater _candidate &&
                        {[_candidate] call X5_fnc_isSpawnSafe} &&
                        {(_humanPlayers findIf {_x distance2D _candidate < 250}) < 0}
                    ) exitWith
                    {
                        _spawnPosition = _candidate;
                    };
                };

                if !(_spawnPosition isEqualTo []) then
                {
                    private _groupSize = _minAI + floor (random ((_maxAI - _minAI + 1) max 1));
                    private _group = [
                        _enemySide,
                        _classNames,
                        _spawnPosition,
                        25,
                        _groupSize
                    ] call X5_fnc_spawnInfantryGroup;

                    if (!isNull _group) then
                    {
                        _group setVariable ["X5AI_ManagedGroup", true, true];
                        _group setVariable ["X5AI_SpawnOwner", _player, true];
                        _group setVariable ["X5AI_SpawnTime", diag_tickTime, false];
                        _group setVariable ["X5AI_LastSpawnPosition", _spawnPosition, false];

                        if (getNumber (_settings >> "debug") > 0) then
                        {
                            diag_log format [
                                "[X5 A3XAI] Spawned infantry group near %1 at %2 (%3 units).",
                                name _player,
                                _spawnPosition,
                                count units _group
                            ];
                        };
                    };
                };
            };
        } forEach _humanPlayers;
    };

    sleep (1 max _checkInterval);
};

missionNamespace setVariable ["X5AI_DynamicInfantryRunning", false];
diag_log "[X5 A3XAI] Dynamic infantry scheduler stopped.";
