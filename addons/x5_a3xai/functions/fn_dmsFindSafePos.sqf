/*
  X5 DMS-style safe-position finder.
  Uses map-specific DMS-style bounds and returns the found position
  from the function scope reliably.
*/
if (!isServer) exitWith {[]};

private _settings = configFile >> "X5_A3XAI_Settings";

private _mapName = worldName;
private _mapClass = _settings >> "X5_A3XAI_DMS_MapConfigs" >> _mapName;

if !(isClass _mapClass) then
{
    _mapClass = _settings >> "X5_A3XAI_DMS_MapConfigs" >> "Default";
};

private _minX = getNumber (_mapClass >> "minX");
private _maxX = getNumber (_mapClass >> "maxX");
private _minY = getNumber (_mapClass >> "minY");
private _maxY = getNumber (_mapClass >> "maxY");

private _playerLimit = getNumber (_mapClass >> "playerNearBlacklist");
private _missionLimit = getNumber (_mapClass >> "missionNearBlacklist");
private _waterLimit = getNumber (_mapClass >> "waterNearBlacklist");
private _surfaceNormalMin = getNumber (_mapClass >> "minSurfaceNormal");
private _attemptMax = (getNumber (_settings >> "dmsFindSafePosAttempts")) max 1;

private _worldSize = worldSize;
private _missions = missionNamespace getVariable ["X5AI_DMS_Missions", []];
private _foundPosition = [];
private _attemptUsed = 0;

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

    private _normal = surfaceNormal _candidate;
    if ((count _normal) < 3) exitWith {false};
    if ((_normal select 2) < _surfaceNormalMin) exitWith {false};

    for "_dir" from 0 to 315 step 45 do
    {
        private _samplePos = _candidate getPos [5, _dir];
        private _sampleNormal = surfaceNormal _samplePos;

        if ((count _sampleNormal) < 3) exitWith
        {
            _candidate = [];
        };

        if ((_sampleNormal select 2) < _surfaceNormalMin) exitWith
        {
            _candidate = [];
        };
    };

    if (_candidate isEqualTo []) exitWith {false};

    if (_playerLimit > 0) then
    {
        {
            if (alive _x && {_candidate distance2D _x < _playerLimit}) exitWith
            {
                _candidate = [];
            };
        } forEach (allPlayers select {alive _x});

        if (_candidate isEqualTo []) exitWith {false};
    };

    if (_missionLimit > 0) then
    {
        {
            private _mPos = _x getOrDefault ["position", []];

            if !(_mPos isEqualTo []) then
            {
                if (_candidate distance2D _mPos < _missionLimit) exitWith
                {
                    _candidate = [];
                };
            };
        } forEach _missions;

        if (_candidate isEqualTo []) exitWith {false};
    };

    true
};

for "_attempt" from 1 to _attemptMax do
{
    _attemptUsed = _attempt;
    private _xMax = (_worldSize - _maxX) max (_minX + 1);
    private _yMax = (_worldSize - _maxY) max (_minY + 1);

    private _candidate = [
        _minX + random ((_xMax - _minX) max 1),
        _minY + random ((_yMax - _minY) max 1),
        0
    ];

    private _flat = _candidate isFlatEmpty [25, -1, -1, 1, -1, false, objNull];

    if !(_flat isEqualTo []) then
    {
        private _flatPos = [_flat select 0, _flat select 1, 0];

        if ([_flatPos] call _isValid) then
        {
            _foundPosition = _flatPos;
        };
    };

    if !(_foundPosition isEqualTo []) exitWith {};
};

if !(_foundPosition isEqualTo []) then
{
    diag_log format [
        "[X5 A3XAI] DMS safe position found | Map=%1 | Attempt=%2 | Position=%3",
        _mapName,
        _attemptUsed,
        _foundPosition
    ];

    missionNamespace setVariable ["X5AI_DMS_LastSafePosition", _foundPosition];
    _foundPosition
}
else
{
    diag_log format [
        "[X5 A3XAI] DMS safe-position search failed | Map=%1 | Attempts=%2",
        _mapName,
        _attemptMax
    ];

    []
};