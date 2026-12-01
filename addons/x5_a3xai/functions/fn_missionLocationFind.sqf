/*
  X5 Mission Location System.
  DMS-style map-wide position finder.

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

private _settings = configFile >> "X5_A3XAI_Settings";

if (_minDistance < 0) then {
    _minDistance = getNumber (_settings >> "missionLocationMinDistance");
};
if (_maxDistance < 0) then {
    _maxDistance = getNumber (_settings >> "missionLocationMaxDistance");
};
if (_missionExclusionRadius < 0) then {
    _missionExclusionRadius = getNumber (_settings >> "missionLocationExclusionRadius");
};
if (_attempts < 0) then {
    _attempts = getNumber (_settings >> "missionLocationSearchAttempts");
};
if (_roadMode < 0) then {
    _roadMode = getNumber (_settings >> "missionLocationRoadMode");
};
if (_roadSearchRange < 0) then {
    _roadSearchRange = getNumber (_settings >> "missionLocationRoadSearchRange");
};
if (_emptyRange < 0) then {
    _emptyRange = getNumber (_settings >> "missionLocationEmptySpaceRange");
};

if (_maxDistance < _minDistance) then {
    private _swap = _minDistance;
    _minDistance = _maxDistance;
    _maxDistance = _swap;
};

_attempts = (floor _attempts) max 1;

private _worldSize = worldSize;
private _edgeBuffer = 100;
private _result = [];

for "_i" from 1 to _attempts do {
    if (_result isEqualTo []) then {

        /*
          DMS-style search:
          choose a random point in the usable world area, then use
          isFlatEmpty to obtain a nearby flat/clear position.
        */
        private _candidate = [
            _edgeBuffer + random ((_worldSize - (_edgeBuffer * 2)) max 1),
            _edgeBuffer + random ((_worldSize - (_edgeBuffer * 2)) max 1),
            0
        ];

        /*
          Keep the mission within the configured distance envelope
          from the selected player/origin.
        */
        private _distance = _candidate distance2D _origin;
        if (
            (_distance >= _minDistance) &&
            (_distance <= _maxDistance) &&
            {!surfaceIsWater _candidate}
        ) then {

            private _flat = _candidate isFlatEmpty [
                5,
                -1,
                -1,
                1,
                -1,
                false,
                objNull
            ];

            if (_flat isNotEqualTo []) then {
                _candidate = _flat;

                /*
                  Road mode is an optional constraint. Mission types that
                  need a road (Roadblock/Convoy) can still perform their own
                  road selection after this generic location search.
                */
                private _roadValid = true;

                if (_roadMode > 0) then {
                    private _roads = _candidate nearRoads _roadSearchRange;

                    if (_roadMode == 2) then {
                        _roadValid = _roads isNotEqualTo [];
                    } else {
                        if (_roads isNotEqualTo []) then {
                            _candidate = getPos (_roads select 0);
                        };
                    };
                };

                if (_roadValid) then {
                    if (
                        [_candidate, _missionExclusionRadius, -1] call X5_fnc_missionLocationIsClear
                    ) then {
                        _result = _candidate;
                    };
                };
            };
        };
    };
};

if (
    _result isEqualTo [] &&
    {getNumber (_settings >> "debug") > 1}
) then {
    diag_log format [
        "[X5 A3XAI] Mission Location: no valid position after %1 attempts | origin %2 | min %3 | max %4",
        _attempts,
        _origin,
        _minDistance,
        _maxDistance
    ];
};

_result
