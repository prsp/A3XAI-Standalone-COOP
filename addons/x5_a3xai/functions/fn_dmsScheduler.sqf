/*
  X5 DMS-style dynamic mission scheduler.

  Timing model follows DMS:
  - random first spawn delay
  - random delay between mission spawns
  - hard active-mission cap
  - no refill loop every few seconds while the cap is full
*/
if (!isServer) exitWith {};

private _settings = configFile >> "X5_A3XAI_Settings";

while {missionNamespace getVariable ["X5AI_DMS_Running", false]} do
{
    private _now = diag_tickTime;
    private _missions = missionNamespace getVariable ["X5AI_DMS_Missions", []];

    _missions = _missions select {_x isEqualType createHashMap};
    missionNamespace setVariable ["X5AI_DMS_Missions", _missions];

    private _maxActive = getNumber (_settings >> "dmsMaxActiveMissions");
    private _activeCount = count _missions;

    private _minPlayers = getNumber (_settings >> "dmsMinPlayerCount");
    private _minFPS = getNumber (_settings >> "dmsMinServerFPS");
    private _playerCount = count (allPlayers select {alive _x});

    private _nextSpawn = missionNamespace getVariable [
        "X5AI_DMS_NextSpawnTime",
        _now + 999999
    ];

    private _debug = getNumber (_settings >> "dmsDebug") > 0;

    if (_debug && {floor (_now) mod 30 < 5}) then
    {
        diag_log format [
            "[X5 A3XAI] DMS scheduler | running=%1 | active=%2/%3 | players=%4 | fps=%5 | nextSpawnIn=%6s | types=%7",
            missionNamespace getVariable ["X5AI_DMS_Running", false],
            _activeCount,
            _maxActive,
            _playerCount,
            diag_fps,
            ((_nextSpawn - _now) max 0),
            getArray (_settings >> "dmsMissionTypes")
        ];
    };

    if (_debug && {_activeCount < _maxActive} && {_now >= _nextSpawn}) then
    {
        diag_log format [
            "[X5 A3XAI] DMS checkpoint: spawn conditions passed | active=%1/%2 | players=%3 | fps=%4",
            _activeCount,
            _maxActive,
            _playerCount,
            diag_fps
        ];
    };

    if (_activeCount < _maxActive && {_now >= _nextSpawn}) then
    {
        if (diag_fps < _minFPS) then
        {
            if (_debug) then
            {
                diag_log format [
                    "[X5 A3XAI] DMS waiting: server FPS %1 < minimum %2.",
                    diag_fps,
                    _minFPS
                ];
            };
        }
        else
        {
            if (_playerCount < _minPlayers) then
            {
                if (_debug) then
                {
                    diag_log format [
                        "[X5 A3XAI] DMS waiting: players %1 < minimum %2.",
                        _playerCount,
                        _minPlayers
                    ];
                };
            }
            else
            {
                private _missionTypes = getArray (_settings >> "dmsMissionTypes");

                if (_missionTypes isEqualTo []) then
                {
                    if (_debug) then
                    {
                        diag_log "[X5 A3XAI] DMS waiting: dmsMissionTypes is empty.";
                    };
                }
                else
                {
                    private _missionType = selectRandom _missionTypes;
                    private _missionId = format [
                        "DMS_%1_%2",
                        floor _now,
                        floor (random 100000)
                    ];

                    if (_debug) then
                    {
                        diag_log format [
                            "[X5 A3XAI] DMS attempting mission | ID=%1 | Type=%2",
                            _missionId,
                            _missionType
                        ];
                    };

                    missionNamespace setVariable ["X5AI_DMS_SafePosition", []];

                    missionNamespace setVariable [
                        "X5AI_DMS_SafePosition",
                        [] call X5_fnc_dmsFindSafePos
                    ];

                    if (
                        (missionNamespace getVariable ["X5AI_DMS_SafePosition", []]) isEqualTo []
                    ) then
                    {
                        diag_log "[X5 A3XAI] DMS safe-position search failed; retrying in 30 seconds.";

                        missionNamespace setVariable [
                            "X5AI_DMS_NextSpawnTime",
                            diag_tickTime + 30
                        ];
                    }
                    else
                    {
                        private _position = missionNamespace getVariable [
                            "X5AI_DMS_SafePosition",
                            []
                        ];

                        private _mission = [
                            _missionId,
                            _missionType,
                            _safePosition
                        ] call X5_fnc_dmsSpawnMission;

                        if (_mission isEqualType createHashMap) then
                        {
                            [_mission] call X5_fnc_dmsRegisterMission;

                            private _minDelay = getNumber (_settings >> "dmsTimeBetweenMissionsMin");
                            private _maxDelay = getNumber (_settings >> "dmsTimeBetweenMissionsMax");
                            private _delay = _minDelay + random ((_maxDelay - _minDelay) max 0);

                            missionNamespace setVariable [
                                "X5AI_DMS_NextSpawnTime",
                                diag_tickTime + _delay
                            ];

                            diag_log format [
                                "[X5 A3XAI] DMS mission spawned | ID=%1 | Type=%2 | Pos=%3 | Active=%4/%5",
                                _missionId,
                                _missionType,
                                _safePosition,
                                _activeCount + 1,
                                _maxActive
                            ];
                        }
                        else
                        {
                            diag_log format [
                                "[X5 A3XAI] DMS mission build failed | ID=%1 | Type=%2",
                                _missionId,
                                _missionType
                            ];

                            missionNamespace setVariable [
                                "X5AI_DMS_NextSpawnTime",
                                diag_tickTime + 30
                            ];
                        };
                    };
                };
            };
        };
    };

    sleep 5;
};
