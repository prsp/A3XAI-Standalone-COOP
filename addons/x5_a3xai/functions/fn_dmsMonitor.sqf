/*
  X5 DMS-style dynamic mission monitor.
  Tracks AI, timeout extension, completion, and cleanup.
*/
if (!isServer) exitWith {};

private _settings = configFile >> "X5_A3XAI_Settings";

while {missionNamespace getVariable ["X5AI_DMS_Running", false]} do
{
    private _missions = missionNamespace getVariable ["X5AI_DMS_Missions", []];

    for "_i" from ((count _missions) - 1) to 0 step -1 do
    {
        private _mission = _missions select _i;

        if !(_mission isEqualType createHashMap) then
        {
            _missions deleteAt _i;
            continue;
        };

        private _groups = _mission getOrDefault ["groups", []];
        private _units = [];

        {
            if !(isNull _x) then
            {
                _units append (units _x);
            };
        } forEach _groups;

        private _aliveUnits = _units select {alive _x};
        private _aiCount = count _aliveUnits;
        private _previousAI = _mission getOrDefault ["previousAI", _aiCount];

        // Diagnostic: when a mission appears to have a final survivor,
        // report exactly which unit/group is still counted.
        if (_aiCount <= 1 && {_aiCount > 0}) then
        {
            {
                diag_log format [
                    "[X5 A3XAI] DMS final-unit diagnostic | Mission=%1 | Unit=%2 | Type=%3 | Group=%4 | Pos=%5 | Vehicle=%6",
                    _mission getOrDefault ["id", "UNKNOWN"],
                    _x,
                    typeOf _x,
                    group _x,
                    getPosATL _x,
                    vehicle _x
                ];
            } forEach _aliveUnits;
        };

        if (
            getNumber (_settings >> "dmsResetMissionTimeoutOnKill") > 0
            && {_aiCount < _previousAI}
        ) then
        {
            _mission set ["lastActivity", diag_tickTime];
        };

        _mission set ["previousAI", _aiCount];

        private _timeout = _mission getOrDefault ["timeout", 1800];
        private _lastActivity = _mission getOrDefault ["lastActivity", diag_tickTime];
        private _elapsed = diag_tickTime - _lastActivity;

        if (_elapsed > getNumber (_settings >> "dmsMissionTimeoutResetFrequency")) then
        {
            private _resetRange = getNumber (_settings >> "dmsMissionTimeoutResetRange");
            if (_resetRange > 0) then
            {
                private _pos = _mission getOrDefault ["position", [0,0,0]];
                if ((allPlayers select {alive _x}) findIf {_x distance2D _pos <= _resetRange} >= 0) then
                {
                    _mission set ["lastActivity", diag_tickTime];
                    _lastActivity = diag_tickTime;
                    _elapsed = 0;
                };
            };
        };

        if (_aiCount <= 0) then
        {
            private _marker = _mission getOrDefault ["marker", ""];
            if !(_marker isEqualTo "") then
            {
                _marker setMarkerColor "ColorBlue";
                _marker setMarkerType "mil_end";
                _marker setMarkerText format ["%1 [COMPLETED]", _mission getOrDefault ["name", "Mission"]];
            };

            [_mission, true] spawn X5_fnc_dmsCleanupMission;
            _missions deleteAt _i;

            diag_log format [
                "[X5 A3XAI] DMS mission completed | ID=%1 | Type=%2",
                _mission getOrDefault ["id", "UNKNOWN"],
                _mission getOrDefault ["type", "UNKNOWN"]
            ];

            continue;
        };

        if (_elapsed > _timeout) then
        {
            private _marker = _mission getOrDefault ["marker", ""];
            if !(_marker isEqualTo "") then
            {
                _marker setMarkerColor "ColorOrange";
                _marker setMarkerType "KIA";
                _marker setMarkerText format ["%1 [TIMED OUT]", _mission getOrDefault ["name", "Mission"]];
            };

            [_mission, false] spawn X5_fnc_dmsCleanupMission;
            _missions deleteAt _i;

            diag_log format [
                "[X5 A3XAI] DMS mission timed out | ID=%1 | Type=%2",
                _mission getOrDefault ["id", "UNKNOWN"],
                _mission getOrDefault ["type", "UNKNOWN"]
            ];

            continue;
        };

        private _marker = _mission getOrDefault ["marker", ""];
        if !(_marker isEqualTo "") then
        {
            _marker setMarkerPos (_mission getOrDefault ["position", [0,0,0]]);
            if (getNumber (_settings >> "dmsMissionMarkerShowAICount") > 0) then
            {
                _marker setMarkerText format [
                    "%1 [%2 Units remaining]",
                    _mission getOrDefault ["name", "Mission"],
                    _aiCount
                ];
            };
        };
    };

    missionNamespace setVariable ["X5AI_DMS_Missions", _missions];

    sleep 5;
};
