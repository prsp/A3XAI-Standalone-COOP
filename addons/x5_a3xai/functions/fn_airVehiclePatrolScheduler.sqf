/*
  Dynamic helicopter/aircraft patrol scheduler.
  Spawns configured Air classes around active players and despawns them
  when no active player remains nearby.
*/
if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_AirVehiclePatrolRunning", false]) exitWith {};
missionNamespace setVariable ["X5AI_AirVehiclePatrolRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";

private _enabled = getNumber (_settings >> "airPatrolsEnabled");
private _minPlayers = getNumber (_settings >> "minPlayersForSpawn");
private _checkInterval = getNumber (_settings >> "airPatrolCheckInterval");
private _spawnMin = getNumber (_settings >> "airSpawnRadiusMin");
private _spawnMax = getNumber (_settings >> "airSpawnRadiusMax");
private _despawnDistance = getNumber (_settings >> "airDespawnDistance");
private _maxPerPlayer = getNumber (_settings >> "maxAirGroupsPerPlayer");
private _patrolRadius = getNumber (_settings >> "airPatrolRadius");
private _classes = missionNamespace getVariable ["X5AI_enemyAirClasses", []];

if (_enabled <= 0) exitWith
{
    missionNamespace setVariable ["X5AI_AirVehiclePatrolRunning", false];
    diag_log "[X5 A3XAI] Air patrols disabled by config.";
};

private _validClasses = _classes select {
    _x isEqualType "" &&
    {_x != ""} &&
    {isClass (configFile >> "CfgVehicles" >> _x)} &&
    {(getNumber (configFile >> "CfgVehicles" >> _x >> "scope")) >= 1} &&
    {_x isKindOf "Air"}
};

if (_validClasses isEqualTo []) exitWith
{
    missionNamespace setVariable ["X5AI_AirVehiclePatrolRunning", false];
    diag_log "[X5 A3XAI] Air patrols disabled: no valid Air classes configured.";
};

diag_log format [
    "[X5 A3XAI] Air patrol scheduler started | radius %1-%2m | max/player %3 | interval %4s | patrol radius %5m",
    _spawnMin, _spawnMax, _maxPerPlayer, _checkInterval, _patrolRadius
];

while {missionNamespace getVariable ["X5AI_AirVehiclePatrolRunning", true]} do
{
    private _players = allPlayers select {
        alive _x &&
        {isPlayer _x} &&
        {!(_x getVariable ["X5AI_DynamicIgnore", false])}
    };

    {
        private _group = _x;
        private _vehicle = _group getVariable ["X5AI_PatrolVehicle", objNull];

        if (isNull _vehicle || {!alive _vehicle}) then
        {
            if !(_group getVariable ["X5AI_NoRespawn", false]) then
            {
                [_group] call X5_fnc_queueRespawn;
            };

            {
                if (_x getVariable ["X5AI_Managed", false]) then
                {
                    deleteVehicle _x;
                };
            } forEach units _group;

            if (
                (count units _group) isEqualTo 0 &&
                {!(_group getVariable ["X5AI_RespawnQueued", false])}
            ) then
            {
                deleteGroup _group;
            };
        }
        else
        {
            if ((count units _group) > 0) then
            {
                private _nearPlayer = _players findIf {
                    _x distance2D (getPosATL _vehicle) <= _despawnDistance
                };

                if (_nearPlayer < 0) then
                {
                    [ _group ] call X5_fnc_cleanupAirVehiclePatrol;
                };
            };
        };
    } forEach (allGroups select {_x getVariable ["X5AI_AirVehiclePatrol", false]});

    if ((count _players) >= _minPlayers) then
    {
        {
            private _player = _x;

            private _active = allGroups select {
                _x getVariable ["X5AI_AirVehiclePatrol", false] &&
                {_x getVariable ["X5AI_SpawnOwner", objNull] isEqualTo _player} &&
                {(count units _x) > 0 || {_x getVariable ["X5AI_RespawnQueued", false]}}
            };

            if ((count _active) < _maxPerPlayer) then
            {
                private _spawnPosition = [];
                private _distance = _spawnMin + random (_spawnMax - _spawnMin);
                private _candidate = (getPosATL _player) getPos [_distance, random 360];

                if (surfaceIsWater _candidate) then
                {
                    _candidate = _candidate getPos [500, random 360];
                };

                if ([_candidate] call X5_fnc_isSpawnSafe) then
                {
                    private _height = 300 + random 200;
                    _candidate set [2, _height];
                    _spawnPosition = _candidate;
                };

                if !(_spawnPosition isEqualTo []) then
                {
                    private _class = selectRandom _validClasses;
                    private _result = [
                        _class,
                        _spawnPosition,
                        _patrolRadius
                    ] call X5_fnc_spawnAirVehiclePatrol;

                    private _group = _result select 0;

                    if (!isNull _group) then
                    {
                        _group setVariable ["X5AI_SpawnOwner", _player, true];

                        if (getNumber (_settings >> "debug") > 0) then
                        {
                            diag_log format [
                                "[X5 A3XAI] Air patrol assigned to %1 | %2 | %3 crew",
                                name _player,
                                _class,
                                count units _group
                            ];
                        };
                    };
                };
            };
        } forEach _players;
    };

    sleep (1 max _checkInterval);
};

missionNamespace setVariable ["X5AI_AirVehiclePatrolRunning", false];
diag_log "[X5 A3XAI] Air patrol scheduler stopped.";
