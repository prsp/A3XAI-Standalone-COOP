/*
  X5 DMS-style safe-position finder.
  Standalone implementation with a reliable BIS_fnc_findSafePos fallback.
*/
if (!isServer) exitWith {[]};

private _settings = configFile >> "X5_A3XAI_Settings";

private _attemptMax = (getNumber (_settings >> "dmsFindSafePosAttempts")) max 1;
private _playerLimit = getNumber (_settings >> "dmsPlayerNearBlacklist");
private _missionLimit = getNumber (_settings >> "dmsMissionNearBlacklist");
private _waterLimit = getNumber (_settings >> "dmsWaterNearBlacklist");
private _surfaceNormalMin = getNumber (_settings >> "dmsMinSurfaceNormal");
private _border = getNumber (_settings >> "dmsMapBorder");

private _worldSize = worldSize;
private _missions = missionNamespace getVariable ["X5AI_DMS_Missions", []];

private _isValid = {
    params ["_pos"];

    if !(_pos isEqualType []) exitWith {false};
    if ((count _pos) < 2) exitWith {false};

    private _candidate = [_pos select 0, _pos select 1, 0];

    if (surfaceIsWater _candidate) exitWith {false};

    if (_waterLimit > 0) then
    {
        for "_dir" from 0 to 315 step 45 do
        {
            if (surfaceIsWater (_candidate getPos [_waterLimit, _dir])) exitWith
            {
                _candidate = [];
            };
        };

        if (_candidate isEqualTo []) exitWith {false};
    };

    if ((surfaceNormal _candidate) select 2 < _surfaceNormalMin) exitWith {false};

    {
        if ((surfaceNormal (_candidate getPos [5, _x])) select 2 < _surfaceNormalMin) exitWith
        {
            _candidate = [];
        };
    } forEach [0,45,90,135,180,225,270,315];

    if (_candidate isEqualTo []) exitWith {false};

    {
        if (alive _x && {_candidate distance2D _x < _playerLimit}) exitWith
        {
            _candidate = [];
        };
    } forEach (allPlayers select {alive _x});

    if (_candidate isEqualTo []) exitWith {false};

    {
        private _mPos = _x getOrDefault ["position", []];

        if !(_mPos isEqualTo [] && {_candidate distance2D _mPos < _missionLimit}) then
        {
        }
        else
        {
            _candidate = [];
        };
    } forEach _missions;

    if (_candidate isEqualTo []) exitWith {false};

    true
};

for "_attempt" from 1 to _attemptMax do
{
    private _candidate = [
        _border + random ((_worldSize - (_border * 2)) max 1),
        _border + random ((_worldSize - (_border * 2)) max 1),
        0
    ];

    private _flat = _candidate isFlatEmpty [25, -1, -1, 1, -1, false, objNull];

    if !(_flat isEqualTo []) then
    {
        _candidate = [_flat select 0, _flat select 1, 0];

        if ([_candidate] call _isValid) exitWith
        {
            diag_log format [
                "[X5 A3XAI] DMS safe position found | Method=random | Attempt=%1 | Position=%2",
                _attempt,
                _candidate
            ];

            missionNamespace setVariable ["X5AI_DMS_LastSafePosition", _candidate];
            _candidate
        };
    };
};

diag_log format [
    "[X5 A3XAI] DMS random safe-position search exhausted after %1 attempts; using BIS_fnc_findSafePos fallback.",
    _attemptMax
];

private _fallbackAttempts = 25;

for "_attempt" from 1 to _fallbackAttempts do
{
    private _candidate = [
        [_worldSize / 2, _worldSize / 2, 0],
        0,
        (_worldSize / 2) max 100,
        25,
        0,
        0.5,
        0
    ] call BIS_fnc_findSafePos;

    if !(_candidate isEqualTo []) then
    {
        if ([_candidate] call _isValid) exitWith
        {
            diag_log format [
                "[X5 A3XAI] DMS safe position found | Method=BIS_fnc_findSafePos | Attempt=%1 | Position=%2",
                _attempt,
                _candidate
            ];

            missionNamespace setVariable ["X5AI_DMS_LastSafePosition", _candidate];
            _candidate
        };
    };
};

diag_log "[X5 A3XAI] ERROR: DMS could not find a valid mission position.";
[]