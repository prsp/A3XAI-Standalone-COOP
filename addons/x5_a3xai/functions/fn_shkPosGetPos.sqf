/*
  X5 SHK_pos position-based selector.
  In: [position/object, distance, direction, water, road, emptySpace]
  Out: position or []
*/
params [
    ["_org", [], [[],"OBJECT"]],
    ["_dst", 0, [0,[]]],
    ["_dir", nil],
    ["_water", 0, [0]],
    ["_road", [0,200], [[]]],
    ["_empty", [], [[],0,"",objNull]]
];

if (_org isEqualType objNull) then {
    if (isNull _org) exitWith {[]};
    _org = getPos _org;
};

if (_dst isEqualType []) then {
    private _min = _dst param [0,0];
    private _max = _dst param [1,_min];
    _dst = _min + random (_max - _min max 0);
};

if (isNil "_dir") then {
    _dir = random 360;
} else {
    if (_dir isEqualType []) then {
        private _min = _dir param [0,0];
        private _max = _dir param [1,_min];
        private _ang = _max - _min;
        if (_ang < 0) then {_ang = _ang + 360};
        _dir = _min + random _ang;
    };
};

private _pos = [_org,_dst,_dir] call X5_fnc_shkPosGetPosCore;

// Water position
switch _water do {
    case 0: {
        if (surfaceIsWater _pos) then {
            private _p = [];
            private _found = false;
            private _d = 0;

            while {_d = _d + 20; !_found && _d < 5000} do {
                for "_i" from 0 to 340 step 20 do {
                    _p = [_pos,_d,_i] call X5_fnc_shkPosGetPosCore;
                    if !(surfaceIsWater _p) exitWith {_found = true};
                };
            };

            if (_found) then {_pos = _p};
        };
    };
    case 1 {};
    case 2: {
        if !(surfaceIsWater _pos) then {
            private _p = [];
            private _found = false;
            private _d = 0;

            while {_d = _d + 20; !_found && _d < 5000} do {
                for "_i" from 0 to 340 step 20 do {
                    _p = [_pos,_d,_i] call X5_fnc_shkPosGetPosCore;
                    if (surfaceIsWater _p) exitWith {_found = true};
                };
            };

            if (_found) then {_pos = _p};
        };
    };
};

// Road position
if (_road isEqualType [] && {count _road > 0} && {(_road param [0,0]) > 0}) then {
    private _mode = _road param [0,0];
    private _range = _road param [1,200];
    private _roads = _pos nearRoads _range;
    private _roadPos = [];

    if (count _roads > 0) then {
        _roadPos = getPos (_roads select 0);

        if (count _roads > 1) then {
            for "_i" from 1 to ((count _roads) - 1) do {
                private _candidate = getPos (_roads select _i);
                if ((_candidate distance _pos) < (_roadPos distance _pos)) then {
                    _roadPos = _candidate;
                };
            };
        };
    };

    switch _mode do {
        case 1: {
            if !(_roadPos isEqualTo []) then {_pos = _roadPos};
        };
        case 2: {
            if !(_roadPos isEqualTo []) then {
                _pos = _roadPos;
            } else {
                _pos = [];
            };
        };
    };
};

// Empty-space search
private _emptyRange = 200;
private _vehicleType = "";

switch true do {
    case (_empty isEqualType objNull): {
        if !(isNull _empty) then {_vehicleType = typeOf _empty};
    };
    case (_empty isEqualType 0): {
        _emptyRange = _empty;
    };
    case (_empty isEqualType ""): {
        _vehicleType = _empty;
    };
    case (_empty isEqualType []): {
        if (count _empty > 0) then {
            _emptyRange = _empty param [0,200];
            private _veh = _empty param [1,""];
            if (_veh isEqualType objNull) then {
                if !(isNull _veh) then {_vehicleType = typeOf _veh};
            } else {
                _vehicleType = _veh;
            };
        };
    };
};

if !(_pos isEqualTo []) then {
    private _emptyPos = _pos findEmptyPosition [0,_emptyRange,_vehicleType];
    if !(_emptyPos isEqualTo []) then {
        _pos = _emptyPos;
    };
};

_pos
