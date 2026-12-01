X5_DMS_SAFE_POS_SEARCH: {/*
  X5 DMS-style safe-position finder.
  Adapted from the DMS blacklist/throttling concept without Exile dependencies.
*/
if (!isServer) exitWith {[]};

private _settings = configFile >> "X5_A3XAI_Settings";

private _attemptMax = getNumber (_settings >> "dmsFindSafePosAttempts");
private _playerLimit = getNumber (_settings >> "dmsPlayerNearBlacklist");
private _missionLimit = getNumber (_settings >> "dmsMissionNearBlacklist");
private _waterLimit = getNumber (_settings >> "dmsWaterNearBlacklist");
private _surfaceNormalMin = getNumber (_settings >> "dmsMinSurfaceNormal");
private _border = getNumber (_settings >> "dmsMapBorder");

private _throttle = getNumber (_settings >> "dmsThrottleBlacklists") > 0;
private _throttleEvery = getNumber (_settings >> "dmsAttemptsUntilThrottle") max 1;
private _throttleCoeff = getNumber (_settings >> "dmsThrottleCoefficient");
private _minThrottleDistance = getNumber (_settings >> "dmsMinThrottledDistance");

private _worldSize = worldSize;
private _missions = missionNamespace getVariable ["X5AI_DMS_Missions", []];
private _foundPosition = [];

for "_attempt" from 1 to _attemptMax do
{
    if (_throttle && {_attempt > 1} && {(_attempt % _throttleEvery) isEqualTo 0}) then
    {
        _playerLimit = (_playerLimit * _throttleCoeff) max _minThrottleDistance;
        _missionLimit = (_missionLimit * _throttleCoeff) max _minThrottleDistance;
        _surfaceNormalMin = (_surfaceNormalMin - 0.005) max 0.75;
    };

    private _candidate = [
        _border + random ((_worldSize - (_border * 2)) max 1),
        _border + random ((_worldSize - (_border * 2)) max 1),
        0
    ];

    private _flat = _candidate isFlatEmpty [25, -1, -1, 1, -1, false, objNull];

    if !(_flat isEqualTo []) then
    {
        _candidate = [_flat select 0, _flat select 1, 0];

        private _valid = true;

        // Reject the candidate itself and the surrounding 8 directions if water is nearby.
        if (_waterLimit > 0) then
        {
            if (surfaceIsWater _candidate) then
            {
                _valid = false;
            }
            else
            {
                for "_dir" from 0 to 359 step 45 do
                {
                    if (surfaceIsWater (_candidate getPos [_waterLimit, _dir])) exitWith
                    {
                        _valid = false;
                    };
                };
            };
        };

        // Candidate slope check.
        if (_valid && {(surfaceNormal _candidate) select 2 < _surfaceNormalMin}) then
        {
            _valid = false;
        };

        // Surrounding slope checks.
        if (_valid) then
        {
            for "_dir" from 0 to 359 step 45 do
            {
                if ((surfaceNormal (_candidate getPos [5, _dir])) select 2 < _surfaceNormalMin) exitWith
                {
                    _valid = false;
                };
            };
        };

        // Player blacklist.
        if (_valid) then
        {
            {
                if (alive _x && {_candidate distance2D _x < _playerLimit}) exitWith
                {
                    _valid = false;
                };
            } forEach (allPlayers select {alive _x});
        };

        // Existing mission blacklist.
        if (_valid) then
        {
            {
                private _mPos = _x getOrDefault ["position", []];

                if !(_mPos isEqualTo []) then
                {
                    if (_candidate distance2D _mPos < _missionLimit) exitWith
                    {
                        _valid = false;
                    };
                };
            } forEach _missions;
        };

        if (_valid) then
        {
            _foundPosition = _candidate;

            diag_log format [
                "[X5 A3XAI] DMS safe position found | Attempt=%1 | Position=%2",
                _attempt,
                _foundPosition
            ];

            breakOut "X5_DMS_SAFE_POS_SEARCH";
        };
    };
};

if !(_foundPosition isEqualTo []) exitWith {_foundPosition};

diag_log format [
    "[X5 A3XAI] DMS safe position search failed after %1 attempts.",
    _attemptMax
];

[]
};