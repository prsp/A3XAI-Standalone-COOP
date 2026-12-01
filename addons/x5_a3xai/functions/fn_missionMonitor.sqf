/*
  X5 Mission Monitor.
  Server-only lifecycle monitor for registered missions.

  Responsibilities in this phase:
    - Track registered missions.
    - Count remaining alive AI from registered groups.
    - Evaluate completion conditions.
    - Evaluate timeout.
    - Transition mission state.
    - Do not perform physical cleanup yet; that belongs to the later
      Mission Builder/Cleanup phase.

  Mission metadata supported here:
    completionType = "kill" | "playerNear" | "external"
    completionRadius = number
    completionPosition = position (optional; defaults to mission position)
    timeout = seconds (0/negative = disabled)
    externalComplete = boolean

  Completion state:
    "ACTIVE" -> "COMPLETED" or "TIMED_OUT"
*/
if (!isServer) exitWith {};

private _interval = getNumber (configFile >> "X5_A3XAI_Settings" >> "missionMonitorCheckInterval");
if (_interval <= 0) then {
    _interval = 5;
};

while {true} do {
    private _missions = [] call X5_fnc_missionList;

    {
        private _mission = _x;

        if (_mission isEqualType createHashMap) then {
            private _state = _mission getOrDefault ["state", "ACTIVE"];

            if (_state isEqualTo "ACTIVE") then {
                private _id = _mission getOrDefault ["id", ""];
                private _type = _mission getOrDefault ["type", ""];
                private _name = _mission getOrDefault ["name", _type];
                private _position = _mission getOrDefault ["position", [0,0,0]];
                private _metadata = _mission getOrDefault ["metadata", createHashMap];

                if !(_metadata isEqualType createHashMap) then {
                    _metadata = createHashMap;
                };

                /*
                  Count all alive units from all registered mission groups.
                  The group list is intentionally tolerant of null/deleted groups.
                */
                private _groups = _mission getOrDefault ["groups", []];
                private _aliveUnits = [];

                {
                    if (!isNull _x) then {
                        _aliveUnits append (units _x select {alive _x});
                    };
                } forEach _groups;

                private _unitsRemaining = count _aliveUnits;

                /*
                  Always publish the current count, even when zero.
                */
                _mission set ["unitsRemaining", _unitsRemaining];

                // Keep the mission marker synchronized with the registry.
                private _completionType = _metadata getOrDefault ["completionType", "kill"];
                private _completionReady = _metadata getOrDefault ["completionReady", false];
                private _completed = false;
                private _timeout = _metadata getOrDefault ["timeout", 0];
                private _elapsed = diag_tickTime - (_mission getOrDefault ["startTime", diag_tickTime]);

                /*
                  Completion checks.
                */
                switch (_completionType) do {
                    case "kill": {
                        _completed = _completionReady && {_unitsRemaining <= 0};
                    };

                    case "playerNear": {
                        private _radius = _metadata getOrDefault ["completionRadius", 50];
                        private _completionPosition = _metadata getOrDefault ["completionPosition", _position];


                            _completed = allPlayers findIf {
                                alive _x && {_x distance2D _completionPosition <= _radius}
                            } >= 0;
                        };
                    };

                    case "external": {
                        _completed = _metadata getOrDefault ["externalComplete", false];
                    };

                    default {
                        diag_log format [
                            "[X5 A3XAI] Mission Monitor: unknown completion type | ID %1 | Type %2",
                            _id,
                            _completionType
                        ];
                    };
                };

                /*
                  Timeout is checked after completion. A mission that reaches
                  its objective on the same monitor tick wins rather than loses.
                */
                if (_completed) then {
                    _mission set ["state", "COMPLETED"];
                    _mission set ["completionTime", diag_tickTime];
                    _mission set ["lastUpdate", diag_tickTime];

                    diag_log format [
                        "[X5 A3XAI] Mission completed | ID %1 | Type %2 | Name %3 | Units %4",
                        _id,
                        _type,
                        _name,
                        _unitsRemaining
                    ];
                } else {
                    if ((_timeout > 0) && {_elapsed >= _timeout}) then {
                        _mission set ["state", "TIMED_OUT"];
                        _mission set ["timeoutTime", diag_tickTime];
                        _mission set ["lastUpdate", diag_tickTime];

                        diag_log format [
                            "[X5 A3XAI] Mission timed out | ID %1 | Type %2 | Name %3 | Units %4 | Elapsed %5",
                            _id,
                            _type,
                            _name,
                            _unitsRemaining,
                            round _elapsed
                        ];
                    } else {
                        _mission set ["lastUpdate", diag_tickTime];

                        if (getNumber (configFile >> "X5_A3XAI_Settings" >> "debug") > 1) then {
                            diag_log format [
                                "[X5 A3XAI] Mission monitor | ID %1 | State ACTIVE | Units %2 | Elapsed %3",
                                _id,
                                _unitsRemaining,
                                round _elapsed
                            ];
                        };
                    };
                };

                // Publish the final state/count for this monitor tick.
                [_id] call X5_fnc_missionMarkerUpdate;
            };
        };
    } forEach _missions;

    sleep _interval;
};
