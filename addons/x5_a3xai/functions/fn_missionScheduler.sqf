/*
  X5 Mission Scheduler.
  Server-only scheduler responsible for:
    - enforcing missionMaxActive
    - selecting a random configured mission type
    - selecting a valid mission location
    - registering a mission in BUILDING state

  Mission-specific spawning belongs to the Mission Builder phase.
  A builder is expected to change BUILDING -> ACTIVE and populate groups,
  objects, vehicles and completion metadata.

  This separation prevents the scheduler from becoming coupled to one
  mission type and keeps the Mission Manager as the single lifecycle source.
*/
if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_MissionSchedulerRunning", false]) exitWith {};

missionNamespace setVariable ["X5AI_MissionSchedulerRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";

private _enabled = getNumber (_settings >> "missionSystemEnabled");
private _interval = getNumber (_settings >> "missionSchedulerCheckInterval");
private _maxActive = getNumber (_settings >> "missionMaxActive");
private _spawnChance = getNumber (_settings >> "missionSpawnChance");
private _missionTypes = getArray (_settings >> "missionTypes");

if (_interval <= 0) then {_interval = 30};
if (_maxActive < 0) then {_maxActive = 0};
if (_spawnChance < 0) then {_spawnChance = 0};
if (_spawnChance > 1) then {_spawnChance = 1};

if (_enabled <= 0 || {_maxActive <= 0}) exitWith {
    missionNamespace setVariable ["X5AI_MissionSchedulerRunning", false];
    diag_log "[X5 A3XAI] Mission scheduler disabled.";
};

if (_missionTypes isEqualTo []) exitWith {
    missionNamespace setVariable ["X5AI_MissionSchedulerRunning", false];
    diag_log "[X5 A3XAI] Mission scheduler disabled: no mission types configured.";
};

diag_log format [
    "[X5 A3XAI] Mission scheduler started | max active %1 | interval %2 | types %3",
    _maxActive,
    _interval,
    _missionTypes
];

while {missionNamespace getVariable ["X5AI_MissionSchedulerRunning", true]} do {
    private _missions = [] call X5_fnc_missionList;

    private _activeCount = count (_missions select {
        private _state = _x getOrDefault ["state", ""];
        _state in ["BUILDING", "ACTIVE"]
    });

    private _slots = (_maxActive - _activeCount) max 0;

    if (_slots > 0) then {
        private _players = allPlayers select {
            alive _x &&
            {isPlayer _x} &&
            {!(_x getVariable ["X5AI_DynamicIgnore", false])}
        };

        if (_players isNotEqualTo []) then {
            for "_slot" from 1 to _slots do {
                if (random 1 <= _spawnChance) then {
                    private _player = selectRandom _players;
                    private _origin = getPos _player;
                    private _type = selectRandom _missionTypes;

                    private _position = [_origin] call X5_fnc_missionLocationFind;

                    if (_position isNotEqualTo []) then {
                        private _id = format [
                            "M_%1_%2",
                            floor diag_tickTime,
                            floor (random 100000)
                        ];

                        private _name = switch (toLower _type) do {
                            case "roadblock": {"Military Roadblock"};
                            case "militarycamp": {"Military Camp"};
                            case "convoy": {"Enemy Convoy"};
                            default {_type};
                        };

                        private _metadata = createHashMapFromArray [
                            ["completionType", "kill"],
                            ["completionReady", false],
                            ["schedulerState", "BUILDING"],
                            ["spawnOrigin", _origin],
                            ["createdByScheduler", true]
                        ];

                        private _mission = [
                            _id,
                            _type,
                            _name,
                            _position,
                            _metadata
                        ] call X5_fnc_missionRegister;

                        if !(_mission isEqualType objNull) then {
                            _mission set ["state", "BUILDING"];
                            _mission set ["lastUpdate", diag_tickTime];

                            if (getNumber (_settings >> "debug") > 0) then {
                                diag_log format [
                                    "[X5 A3XAI] Mission scheduled | ID %1 | Type %2 | Pos %3 | Origin %4",
                                    _id,
                                    _type,
                                    _position,
                                    _origin
                                ];
                            };

                            [_id] call X5_fnc_missionMarkerUpdate;

                            if !([_id] call X5_fnc_missionBuilder) then {
                                if (getNumber (_settings >> "debug") > 0) then {
                                    diag_log format [
                                        "[X5 A3XAI] Mission scheduler: builder failed | ID %1 | Type %2",
                                        _id,
                                        _type
                                    ];
                                };
                            };
                        };
                    } else {
                        if (getNumber (_settings >> "debug") > 1) then {
                            diag_log format [
                                "[X5 A3XAI] Mission scheduler: no valid location found near %1.",
                                _origin
                            ];
                        };
                    };
                };
            };
        };
    };

    sleep (1 max _interval);
};

missionNamespace setVariable ["X5AI_MissionSchedulerRunning", false];
diag_log "[X5 A3XAI] Mission scheduler stopped.";
