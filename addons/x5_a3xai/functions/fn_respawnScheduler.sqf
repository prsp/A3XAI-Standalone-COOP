/*
  X5 A3XAI standalone respawn/cleanup scheduler.

  Replaces the Exile/A3XAI respawn queue with mission-local records.
  It handles infantry, land patrol and air patrol groups.

  A respawn is only performed when the relevant COOP player activity still
  exists. If the area is no longer active, the old group is cleaned up and
  the scheduler leaves future spawning to the normal patrol scheduler.

  No Exile dependency and no HandleDamage manipulation.
*/
if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_RespawnSchedulerRunning", false]) exitWith {};
missionNamespace setVariable ["X5AI_RespawnSchedulerRunning", true];
missionNamespace setVariable ["X5AI_RespawnQueue", []];

private _settings = configFile >> "X5_A3XAI_Settings";
private _interval = getNumber (_settings >> "respawnCheckInterval");
private _debug = getNumber (_settings >> "debug");

diag_log format [
    "[X5 A3XAI] Respawn scheduler started | check interval %1s",
    _interval
];

while {missionNamespace getVariable ["X5AI_RespawnSchedulerRunning", true]} do
{
    private _queue = missionNamespace getVariable ["X5AI_RespawnQueue", []];
    private _newQueue = [];

    {
        private _entry = _x;
        private _due = _entry select 0;
        private _type = _entry select 1;
        private _data = _entry select 2;
        private _oldGroup = _entry select 3;

        if (diag_tickTime < _due) then
        {
            _newQueue pushBack _entry;
        }
        else
        {
            private _spawnedGroup = grpNull;
            private _keepQueue = false;

            // All respawns require at least one active human player.
            private _players = allPlayers select {
                alive _x &&
                {isPlayer _x} &&
                {!(_x getVariable ["X5AI_DynamicIgnore", false])}
            };

            switch (_type) do
            {
                case "INFANTRY_DYNAMIC":
                {
                    private _side = _data select 0;
                    private _classes = _data select 1;
                    private _count = _data select 2;
                    private _lastPos = _data select 3;
                    private _spawnMin = _data select 4;
                    private _spawnMax = _data select 5;
                    private _despawn = _data select 6;

                    private _nearPlayers = _players select {
                        _x distance2D _lastPos <= _despawn
                    };

                    if !(_nearPlayers isEqualTo []) then
                    {
                        private _anchorPlayer = _nearPlayers select 0;
                        private _spawnPosition = [];

                        for "_attempt" from 1 to 12 do
                        {
                            private _candidate = (getPosATL _anchorPlayer) getPos [
                                _spawnMin + random (_spawnMax - _spawnMin),
                                random 360
                            ];

                            if (
                                !surfaceIsWater _candidate &&
                                {[_candidate] call X5_fnc_isSpawnSafe} &&
                                {(_players findIf {_x distance2D _candidate < 250}) < 0}
                            ) exitWith
                            {
                                _spawnPosition = _candidate;
                            };
                        };

                        if !(_spawnPosition isEqualTo []) then
                        {
                            _spawnedGroup = [
                                _side,
                                _classes,
                                _spawnPosition,
                                25,
                                _count
                            ] call X5_fnc_spawnInfantryGroup;
                        }
                        else
                        {
                            _keepQueue = true;
                        };
                    };
                };

                case "INFANTRY_STATIC":
                {
                    private _side = _data select 0;
                    private _classes = _data select 1;
                    private _count = _data select 2;
                    private _center = _data select 3;
                    private _patrolRadius = _data select 4;
                    private _activationRadius = _data select 5;
                    private _areaKey = _data select 6;
                    private _areaName = _data select 7;
                    private _areaType = _data select 8;

                    private _nearPlayers = _players select {
                        _x distance2D _center <= _activationRadius
                    };

                    if !(_nearPlayers isEqualTo []) then
                    {
                        private _spawnPosition = [];

                        for "_attempt" from 1 to 12 do
                        {
                            private _candidate = _center getPos [
                                random _patrolRadius,
                                random 360
                            ];

                            if (
                                !surfaceIsWater _candidate &&
                                {[_candidate] call X5_fnc_isSpawnSafe} &&
                                {(_players findIf {_x distance2D _candidate < 150}) < 0}
                            ) exitWith
                            {
                                private _empty = _candidate findEmptyPosition [0, 8, selectRandom _classes];
                                _spawnPosition = if (_empty isEqualTo []) then {_candidate} else {_empty};
                            };
                        };

                        if !(_spawnPosition isEqualTo []) then
                        {
                            _spawnedGroup = [
                                _side,
                                _classes,
                                _spawnPosition,
                                20,
                                _count
                            ] call X5_fnc_spawnInfantryGroup;

                            if (!isNull _spawnedGroup) then
                            {
                                _spawnedGroup setVariable ["X5AI_StaticPatrol", true, true];
                                _spawnedGroup setVariable ["X5AI_StaticAreaKey", _areaKey, true];
                                _spawnedGroup setVariable ["X5AI_StaticAreaName", _areaName, true];
                                _spawnedGroup setVariable ["X5AI_StaticAreaType", _areaType, true];
                                _spawnedGroup setVariable ["X5AI_StaticCenter", _center, false];
                                _spawnedGroup setVariable ["X5AI_StaticActivationRadius", _activationRadius, false];
                                _spawnedGroup setVariable ["X5AI_PatrolRadius", _patrolRadius, false];
                                [_spawnedGroup, _center, _patrolRadius] call X5_fnc_staticPatrolWaypoints;
                            };
                        }
                        else
                        {
                            _keepQueue = true;
                        };
                    };
                };

                case "LAND":
                {
                    private _class = _data select 0;
                    private _lastPos = _data select 1;
                    private _patrolRadius = _data select 2;
                    private _spawnMin = _data select 3;
                    private _spawnMax = _data select 4;
                    private _despawn = _data select 5;
                    private _owner = _data select 6;

                    private _nearPlayers = _players select {
                        _x distance2D _lastPos <= _despawn
                    };

                    if !(_nearPlayers isEqualTo []) then
                    {
                        private _anchor = _nearPlayers select 0;
                        private _spawnPosition = [];

                        for "_attempt" from 1 to 15 do
                        {
                            private _candidate = (getPosATL _anchor) getPos [
                                _spawnMin + random (_spawnMax - _spawnMin),
                                random 360
                            ];

                            if (
                                !surfaceIsWater _candidate &&
                                {[_candidate] call X5_fnc_isSpawnSafe}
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
                            private _result = [
                                _class,
                                _spawnPosition,
                                _patrolRadius
                            ] call X5_fnc_spawnLandVehiclePatrol;

                            _spawnedGroup = _result select 0;
                            if (!isNull _spawnedGroup) then
                            {
                                _spawnedGroup setVariable ["X5AI_SpawnOwner", _owner, true];
                            };
                        }
                        else
                        {
                            _keepQueue = true;
                        };
                    };
                };

                case "AIR":
                {
                    private _class = _data select 0;
                    private _lastPos = _data select 1;
                    private _patrolRadius = _data select 2;
                    private _spawnMin = _data select 3;
                    private _spawnMax = _data select 4;
                    private _despawn = _data select 5;
                    private _owner = _data select 6;

                    private _nearPlayers = _players select {
                        _x distance2D _lastPos <= _despawn
                    };

                    if !(_nearPlayers isEqualTo []) then
                    {
                        private _anchor = _nearPlayers select 0;
                        private _spawnPosition = (getPosATL _anchor) getPos [
                            _spawnMin + random (_spawnMax - _spawnMin),
                            random 360
                        ];

                        if (surfaceIsWater _spawnPosition) then
                        {
                            _spawnPosition = _spawnPosition getPos [500, random 360];
                        };

                        if ([_spawnPosition] call X5_fnc_isSpawnSafe) then
                        {
                            _spawnPosition set [2, 300 + random 200];

                            private _result = [
                                _class,
                                _spawnPosition,
                                _patrolRadius
                            ] call X5_fnc_spawnAirVehiclePatrol;

                            _spawnedGroup = _result select 0;
                            if (!isNull _spawnedGroup) then
                            {
                                _spawnedGroup setVariable ["X5AI_SpawnOwner", _owner, true];
                            };
                        }
                        else
                        {
                            _keepQueue = true;
                        };
                    };
                };
            };

            if (!isNull _spawnedGroup) then
            {
                if (!isNull _oldGroup) then
                {
                    _oldGroup setVariable ["X5AI_NoRespawn", true, false];
                    {
                        if (!alive _x) then {deleteVehicle _x};
                    } forEach units _oldGroup;
                    if ((count units _oldGroup) isEqualTo 0) then
                    {
                        deleteGroup _oldGroup;
                    };
                };

                if (_debug > 0) then
                {
                    diag_log format [
                        "[X5 A3XAI] Respawned %1 group %2 after %3s.",
                        _type,
                        _spawnedGroup,
                        round (diag_tickTime - (_due - 0))
                    ];
                };
            }
            else
            {
                if (_keepQueue) then
                {
                    _newQueue pushBack [diag_tickTime + 30, _type, _data, _oldGroup];
                }
                else
                {
                    // Area is no longer active. Do not keep a dead group alive
                    // indefinitely; normal spawn schedulers will recreate it
                    // when a player returns.
                    if (!isNull _oldGroup) then
                    {
                        _oldGroup setVariable ["X5AI_NoRespawn", true, false];
                        {
                            if (!alive _x) then {deleteVehicle _x};
                        } forEach units _oldGroup;
                        if ((count units _oldGroup) isEqualTo 0) then
                        {
                            deleteGroup _oldGroup;
                        };
                    };
                };
            };
        };
    } forEach _queue;

    missionNamespace setVariable ["X5AI_RespawnQueue", _newQueue];
    sleep (1 max _interval);
};

missionNamespace setVariable ["X5AI_RespawnSchedulerRunning", false];
diag_log "[X5 A3XAI] Respawn scheduler stopped.";
