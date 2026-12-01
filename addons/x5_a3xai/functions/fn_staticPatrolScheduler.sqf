/*
  Static patrol scheduler.
  Builds patrol areas from the current world's CfgWorlds >> Names entries.
  Supported location types: NameCityCapital, NameCity, NameVillage, NameLocal.

  A patrol is created only while a human player is close enough to the area.
  The group is tied to the area and is removed after all players leave the
  activation radius. If the group is destroyed while players remain nearby,
  a replacement is allowed after the configured respawn delay.
*/

if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_StaticPatrolRunning", false]) exitWith {};
missionNamespace setVariable ["X5AI_StaticPatrolRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";

private _enabled = getNumber (_settings >> "staticSpawnsEnabled");
private _checkInterval = getNumber (_settings >> "staticCheckInterval");
private _activationBuffer = getNumber (_settings >> "staticActivationBuffer");
private _respawnDelay = getNumber (_settings >> "staticRespawnDelay");
private _spawnChance = getNumber (_settings >> "staticSpawnChance");
private _maxGroupsPerArea = getNumber (_settings >> "staticMaxGroupsPerArea");
private _patrolMin = getNumber (_settings >> "staticPatrolMinRadius");
private _patrolMax = getNumber (_settings >> "staticPatrolMaxRadius");
private _classNames = getArray (_settings >> "enemyInfantryClasses");
private _enemySideName = toUpper (getText (_settings >> "enemySide"));

if (_enabled <= 0) exitWith
{
    missionNamespace setVariable ["X5AI_StaticPatrolRunning", false];
    diag_log "[X5 A3XAI] Static patrol spawning disabled by config.";
};

if (_classNames isEqualTo []) exitWith
{
    missionNamespace setVariable ["X5AI_StaticPatrolRunning", false];
    diag_log "[X5 A3XAI] Static patrol spawning disabled: no infantry classes configured.";
};

private _enemySide = switch (_enemySideName) do
{
    case "WEST": {west};
    case "INDEPENDENT": {resistance};
    case "RESISTANCE": {resistance};
    case "CIVILIAN": {civilian};
    default {east};
};

private _worldNames = configFile >> "CfgWorlds" >> worldName >> "Names";
private _locationConfigs = "true" configClasses _worldNames;
private _areas = [];

{
    private _type = getText (_x >> "type");
    if (_type in ["NameCityCapital", "NameCity", "NameVillage", "NameLocal"]) then
    {
        private _position = getArray (_x >> "position");
        if ((count _position) >= 2) then
        {
            private _name = getText (_x >> "name");
            if (_name isEqualTo "") then {_name = configName _x};

            private _radiusA = getNumber (_x >> "radiusA");
            private _radiusB = getNumber (_x >> "radiusB");
            private _areaRadius = ((_radiusA max _radiusB) max 100);

            private _patrolRadius = ((_areaRadius min _patrolMax) max _patrolMin);

            private _countCfg = switch (_type) do
            {
                case "NameCityCapital":
                {
                    [
                        getNumber (_settings >> "staticMinAI_capitalCity"),
                        getNumber (_settings >> "staticAddAI_capitalCity")
                    ]
                };
                case "NameCity":
                {
                    [
                        getNumber (_settings >> "staticMinAI_city"),
                        getNumber (_settings >> "staticAddAI_city")
                    ]
                };
                case "NameVillage":
                {
                    [
                        getNumber (_settings >> "staticMinAI_village"),
                        getNumber (_settings >> "staticAddAI_village")
                    ]
                };
                default
                {
                    [
                        getNumber (_settings >> "staticMinAI_remoteArea"),
                        getNumber (_settings >> "staticAddAI_remoteArea")
                    ]
                };
            };

            _areas pushBack [
                _name,
                _type,
                [_position select 0, _position select 1, 0],
                _areaRadius,
                _patrolRadius,
                _countCfg select 0,
                _countCfg select 1,
                str (configName _x)
            ];
        };
    };
} forEach _locationConfigs;

missionNamespace setVariable ["X5AI_StaticPatrolAreas", _areas];

diag_log format [
    "[X5 A3XAI] Static patrol scheduler started | %1 areas | activation buffer %2m",
    count _areas,
    _activationBuffer
];

while {missionNamespace getVariable ["X5AI_StaticPatrolRunning", true]} do
{
    private _players = allPlayers select
    {
        alive _x &&
        {isPlayer _x} &&
        {!(_x getVariable ["X5AI_DynamicIgnore", false])}
    };

    {
        private _area = _x;
        private _areaName = _area select 0;
        private _areaType = _area select 1;
        private _center = _area select 2;
        private _areaRadius = _area select 3;
        private _patrolRadius = _area select 4;
        private _minAI = _area select 5;
        private _addAI = _area select 6;
        private _areaKey = _area select 7;

        private _activationRadius = _areaRadius + _activationBuffer;

        private _nearPlayers = _players select
        {
            _x distance2D _center <= _activationRadius
        };

        private _groups = allGroups select
        {
            _x getVariable ["X5AI_StaticPatrol", false] &&
            {_x getVariable ["X5AI_StaticAreaKey", ""] isEqualTo _areaKey}
        };

        // Remove the patrol once nobody is close to its area.
        if (_nearPlayers isEqualTo []) then
        {
            {
                [_x] call X5_fnc_cleanupGroup;
            } forEach _groups;
        }
        else
        {
            // Remove empty/dead group references and retain the latest spawn time.
            private _liveGroups = _groups select
            {
                (count units _x) > 0
            };

            if ((count _liveGroups) < _maxGroupsPerArea) then
            {
                private _canRespawn = true;

                {
                    private _lastSpawn = _x getVariable ["X5AI_StaticLastSpawn", -1];
                    if (_lastSpawn >= 0 && {(diag_tickTime - _lastSpawn) < _respawnDelay}) then
                    {
                        _canRespawn = false;
                    };
                } forEach _groups;

                if (_canRespawn && {random 1 <= _spawnChance}) then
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
                            private _empty = _candidate findEmptyPosition [0, 8, selectRandom _classNames];
                            _spawnPosition = if (_empty isEqualTo []) then {_candidate} else {_empty};
                        };
                    };

                    if !(_spawnPosition isEqualTo []) then
                    {
                        private _totalAI = _minAI + floor (random (_addAI + 1));

                        private _group = [
                            _enemySide,
                            _classNames,
                            _spawnPosition,
                            20
                        ] call X5_fnc_spawnInfantryGroup;

                        if (!isNull _group) then
                        {
                            _group setVariable ["X5AI_StaticPatrol", true, true];
                            _group setVariable ["X5AI_StaticAreaKey", _areaKey, true];
                            _group setVariable ["X5AI_StaticAreaName", _areaName, true];
                            _group setVariable ["X5AI_StaticAreaType", _areaType, true];
                            _group setVariable ["X5AI_StaticLastSpawn", diag_tickTime, false];

                            // The generic spawn helper creates one unit per configured classname.
                            // Resize the group to the requested area-specific count by adding more
                            // units from the same config list.
                            while {count units _group < _totalAI} do
                            {
                                private _class = selectRandom _classNames;
                                private _unit = _group createUnit [
                                    _class,
                                    _spawnPosition,
                                    [],
                                    5,
                                    "FORM"
                                ];

                                if (!isNull _unit) then
                                {
                                    [_unit] call X5_fnc_applyLoadout;
                                    _unit enableFatigue false;
                                    _unit setVariable ["X5AI_Managed", true, true];
                                    _unit addEventHandler ["Killed", {
                                        params ["_dead"];
                                        _dead setVariable ["X5AI_DeathProcessed", true, true];
                                    }];
                                };
                            };

                            [_group, _center, _patrolRadius] call X5_fnc_staticPatrolWaypoints;

                            if (getNumber (_settings >> "debug") > 0) then
                            {
                                diag_log format [
                                    "[X5 A3XAI] Static patrol spawned at %1 (%2) | %3 units | patrol radius %4m",
                                    _areaName,
                                    _areaType,
                                    count units _group,
                                    _patrolRadius
                                ];
                            };
                        };
                    };
                };
            };
        };
    } forEach _areas;

    sleep (1 max _checkInterval);
};

missionNamespace setVariable ["X5AI_StaticPatrolRunning", false];
diag_log "[X5 A3XAI] Static patrol scheduler stopped.";
