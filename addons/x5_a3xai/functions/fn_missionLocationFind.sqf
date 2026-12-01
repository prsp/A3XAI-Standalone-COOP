/*
  X5 Mission Location System.
  Selects a valid mission position while preventing overlap with
  active missions and nearby players.

  In:
    [
      origin,
      optional min distance,
      optional max distance,
      optional mission exclusion radius,
      optional search attempts,
      optional road mode,
      optional road search range,
      optional empty-space range
    ]

  Road mode:
    0 = anywhere on land
    1 = prefer nearest road
    2 = require a road

  Out:
    valid position or []
*/
if (!isServer) exitWith {[]};

params [
    ["_origin", [], [[], objNull], [2,3]],
    ["_minDistance", -1, [0]],
    ["_maxDistance", -1, [0]],
    ["_missionExclusionRadius", -1, [0]],
    ["_attempts", -1, [0]],
    ["_roadMode", -1, [0]],
    ["_roadSearchRange", -1, [0]],
    ["_emptyRange", -1, [0]]
];

if (_origin isEqualType objNull) then {
    if (isNull _origin) exitWith {[]};
    _origin = getPos _origin;
};

if !(_origin isEqualType []) exitWith {[]};
if (count _origin < 2) exitWith {[]};

if (_minDistance < 0) then {
    _minDistance = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationMinDistance"
    );
};

if (_maxDistance < 0) then {
    _maxDistance = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationMaxDistance"
    );
};

if (_missionExclusionRadius < 0) then {
    _missionExclusionRadius = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationExclusionRadius"
    );
};

if (_attempts < 0) then {
    _attempts = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationSearchAttempts"
    );
};

if (_roadMode < 0) then {
    _roadMode = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationRoadMode"
    );
};

if (_roadSearchRange < 0) then {
    _roadSearchRange = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationRoadSearchRange"
    );
};

if (_emptyRange < 0) then {
    _emptyRange = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationEmptySpaceRange"
    );
};

if (_maxDistance < _minDistance) then {
    private _swap = _minDistance;
    _minDistance = _maxDistance;
    _maxDistance = _swap;
};

_attempts = floor _attempts max 1;

private _worldSize = worldSize;
private _edgeBuffer = 100;
private _result = [];

for "_i" from 1 to _attempts do {
    if (_result isEqualTo []) then {
        private _candidate = [];
        private _candidateResult = [
            _origin,
            [_minDistance, _maxDistance],
            [0,360],
            0,
            [_roadMode, _roadSearchRange],
            _emptyRange
        ] call X5_fnc_shkPosGetPos;

        if !(isNil "_candidateResult") then {
            _candidate = _candidateResult;
        };

        if !(_candidate isEqualTo []) then {
            private _x = _candidate select 0;
            private _y = _candidate select 1;

            /*
              Reject candidates outside the usable map boundary.
            */
            if (
                (_x >= _edgeBuffer) &&
                (_y >= _edgeBuffer) &&
                (_x <= (_worldSize - _edgeBuffer)) &&
                (_y <= (_worldSize - _edgeBuffer))
            ) then {
                if (
                    [_candidate, _missionExclusionRadius] call X5_fnc_missionLocationIsClear
                ) then {
                    _result = _candidate;
                };
            };
        };
    };
};

_result
