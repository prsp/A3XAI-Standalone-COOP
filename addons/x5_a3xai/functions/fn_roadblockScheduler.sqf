/*
  Dynamic roadblock scheduler.
  Roadblocks are spawned on real road positions near human players.
  Each roadblock owns its AI and barrier objects and is cleaned up when
  players leave the configured activation envelope.
*/

if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_RoadblockRunning", false]) exitWith {};
missionNamespace setVariable ["X5AI_RoadblockRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";

private _enabled = getNumber (_settings >> "roadblocksEnabled");
private _checkInterval = getNumber (_settings >> "roadblockCheckInterval");
private _activationRange = getNumber (_settings >> "roadblockActivationRange");
private _despawnRange = getNumber (_settings >> "roadblockDespawnRange");
private _maxPerPlayer = getNumber (_settings >> "roadblockMaxPerPlayer");
private _spawnChance = getNumber (_settings >> "roadblockSpawnChance");
private _cooldown = getNumber (_settings >> "roadblockRespawnCooldown");

if (_enabled <= 0) exitWith {
    missionNamespace setVariable ["X5AI_RoadblockRunning", false];
    diag_log "[X5 A3XAI] Roadblock spawning disabled by config.";
};

private _classNames = missionNamespace getVariable ["X5AI_enemyInfantryClasses", []];
if (_classNames isEqualTo []) exitWith {
    missionNamespace setVariable ["X5AI_RoadblockRunning", false];
    diag_log "[X5 A3XAI] Roadblock spawning disabled: no infantry classes.";
};

diag_log format [
    "[X5 A3XAI] Roadblock scheduler started | activation %1m | despawn %2m | max/player %3",
    _activationRange,
    _despawnRange,
    _maxPerPlayer
];

while {missionNamespace getVariable ["X5AI_RoadblockRunning", true]} do
{
    private _players = allPlayers select {
        alive _x &&
        {isPlayer _x} &&
        {!(_x getVariable ["X5AI_DynamicIgnore", false])}
    };

    private _groups = allGroups select {
        _x getVariable ["X5AI_Roadblock", false]
    };

    // Cleanup roadblocks that no longer have a nearby human player.
    {
        private _group = _x;
        private _pos = _group getVariable ["X5AI_RoadblockPosition", [0,0,0]];
        private _near = _players findIf {_x distance2D _pos <= _despawnRange};

        if (_near < 0 || {count units _group isEqualTo 0}) then {
            [_group] call X5_fnc_cleanupRoadblock;
        };
    } forEach _groups;

    // Spawn at most the configured number of roadblocks for each player.
    {
        private _player = _x;
        private _nearGroups = _groups select {
            !isNull _x &&
            {_x getVariable ["X5AI_Roadblock", false]} &&
            {_player distance2D (_x getVariable ["X5AI_RoadblockPosition", [0,0,0]]) <= _activationRange}
        };

        if (count _nearGroups < _maxPerPlayer && {random 1 <= _spawnChance}) then {
            private _last = _player getVariable ["X5AI_RoadblockLastSpawn", -1];
            private _cooldownReady = _last < 0 || {(diag_tickTime - _last) >= _cooldown};

            if (_cooldownReady) then {
                private _id = format ["RB_%1_%2", owner _player, floor diag_tickTime];
                private _group = grpNull;
                _group = [_player getPos [random _activationRange, random 360], _id] call X5_fnc_spawnRoadblock;

                if (!isNull _group) then {
                    _player setVariable ["X5AI_RoadblockLastSpawn", diag_tickTime, false];
                };
            };
        };
    } forEach _players;

    sleep (1 max _checkInterval);
};

missionNamespace setVariable ["X5AI_RoadblockRunning", false];
diag_log "[X5 A3XAI] Roadblock scheduler stopped.";
