/*
  Validate one candidate position for the X5 Mission Location System.

  In:
    [position, missionExclusionRadius, playerExclusionRadius]

  Out:
    true when the position is clear for a new mission.
*/
if (!isServer) exitWith {false};

params [
    ["_position", [], [[]], [2,3]],
    ["_missionExclusionRadius", -1, [0]],
    ["_playerExclusionRadius", -1, [0]]
];

if (count _position < 2) exitWith {false};

if (_missionExclusionRadius < 0) then {
    _missionExclusionRadius = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationExclusionRadius"
    );
};

if (_playerExclusionRadius < 0) then {
    _playerExclusionRadius = getNumber (
        configFile >> "X5_A3XAI_Settings" >> "missionLocationPlayerExclusion"
    );
};

/*
  Keep mission locations outside configured safe zones.
*/
if !([_position, 0] call X5_fnc_isSpawnSafe) exitWith {false};

/*
  Do not place a mission on top of another active mission.
  Completed/timed-out missions are intentionally ignored.
*/
private _missionBlocked = false;
private _missions = [] call X5_fnc_missionList;

{
    if (!_missionBlocked && {_x isEqualType createHashMap}) then {
        private _state = _x getOrDefault ["state", "ACTIVE"];

        if (_state in ["BUILDING", "ACTIVE"]) then {
            private _existingPosition = _x getOrDefault ["position", []];

            if (
                (count _existingPosition >= 2) &&
                {(_position distance2D _existingPosition) < _missionExclusionRadius}
            ) then {
                _missionBlocked = true;
            };
        };
    };
} forEach _missions;

if (_missionBlocked) exitWith {false};

/*
  Avoid spawning the mission directly beside a player.
  This is separate from the search origin distance because another
  player may be closer to the candidate than the origin player.
*/
if (_playerExclusionRadius > 0) then {
    private _nearPlayer = allPlayers findIf {
        alive _x && {(_x distance2D _position) < _playerExclusionRadius}
    };

    if (_nearPlayer >= 0) exitWith {false};
};

true
