/*
  Dynamic land vehicle patrol scheduler.
  Spawns configured enemy land vehicles on roads around active players.
  Patrols are despawned when no active player remains within despawnDistance.
*/
if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_LandVehiclePatrolRunning", false]) exitWith {};
missionNamespace setVariable ["X5AI_LandVehiclePatrolRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";

private _enabled = getNumber (_settings >> "vehiclePatrolsEnabled");
private _minPlayers = getNumber (_settings >> "minPlayersForSpawn");
private _checkInterval = getNumber (_settings >> "vehiclePatrolCheckInterval");
private _spawnMin = getNumber (_settings >> "vehicleSpawnRadiusMin");
private _spawnMax = getNumber (_settings >> "vehicleSpawnRadiusMax");
private _despawnDistance = getNumber (_settings >> "despawnDistance");
private _maxPerPlayer = getNumber (_settings >> "maxVehicleGroupsPerPlayer");
private _patrolRadius = getNumber (_settings >> "vehiclePatrolRadius");
private _classNames = missionNamespace getVariable ["X5AI_enemyVehicleClasses", []];

if (_enabled <= 0) exitWith
{
    missionNamespace setVariable ["X5AI_LandVehiclePatrolRunning", false];
    diag_log "[X5 A3XAI] Land vehicle patrols disabled by config.";
};

private _validClasses = _classNames select {
    _x isEqualType "" &&
    {_x != ""} &&
    {isClass (configFile >> "CfgVehicles" >> _x)} &&
    {(getNumber (configFile >> "CfgVehicles" >> _x >> "scope")) >= 1} &&
    {_x isKindOf "LandVehicle"}
};

if (_validClasses isEqualTo []) exitWith
{
    missionNamespace setVariable ["X5AI_LandVehiclePatrolRunning", false];
    diag_log "[X5 A3XAI] Land vehicle patrols disabled: no valid LandVehicle classes configured.";
};

diag_log format [
    "[X5 A3XAI] Land vehicle patrol scheduler started | radius %1-%2m | max/player %3 | interval %4s | patrol radius %5m",
    _spawnMin, _spawnMax, _maxPerPlayer, _checkInterval, _patrolRadius
];

while {missionNamespace getVariable ["X5AI_LandVehiclePatrolRunning", true]} do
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
    } forEach (allGroups select {_x getVariable ["X5AI_LandVehiclePatrol", false]});

    if ((count _players) >= _minPlayers) then
    {
        {
            private _player = _x;

            private _active = allGroups select {
                _x getVariable ["X5AI_LandVehiclePatrol", false] &&
                {_x getVariable ["X5AI_SpawnOwner", objNull] isEqualTo _player} &&
                {(count units _x) > 0 || {_x getVariable ["X5AI_RespawnQueued", false]}}
            };

            if ((count _active) < _maxPerPlayer) then
            {
                private _spawnPosition = [];

                for "_attempt" from 1 to 15 do
                {
                    private _distance = _spawnMin + random (_spawnMax - _spawnMin);
                    private _candidate = (getPosATL _player) getPos [_distance, random 360];

                    if (
                        !surfaceIsWater _candidate &&
                        {[_candidate] call X5_fnc_isSpawnSafe} &&
                        {(_players findIf {_x distance2D _candidate < 300}) < 0}
                    ) then
                    {
                        private _roads = _candidate nearRoads 150;
                        if !(_roads isEqualTo []) exitWith
                        {
                            _spawnPosition = getPosATL (_roads select 0);
                        };
                    };
                };

                if !(_spawnPosition isEqualTo []) then
                {
                    private _vehicleClass = selectRandom _validClasses;
                    private _result = [
                        _vehicleClass,
                        _spawnPosition,
                        _patrolRadius
                    ] call X5_fnc_spawnLandVehiclePatrol;

                    private _group = _result select 0;

                    if (!isNull _group) then
                    {
                        _group setVariable ["X5AI_SpawnOwner", _player, true];

                        if (getNumber (_settings >> "debug") > 0) then
                        {
                            diag_log format [
                                "[X5 A3XAI] Land vehicle patrol assigned to %1 | %2 | %3 units",
                                name _player,
                                _vehicleClass,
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

missionNamespace setVariable ["X5AI_LandVehiclePatrolRunning", false];
diag_log "[X5 A3XAI] Land vehicle patrol scheduler stopped.";
