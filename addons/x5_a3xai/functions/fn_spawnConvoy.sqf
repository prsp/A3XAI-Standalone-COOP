/*
  Spawn one X5 Convoy mission.
  In: [centerPosition, missionId]
  Out: HashMap or objNull

  Creates a moving vehicle convoy on a road network.
  Each vehicle receives its own AI crew group and a shared route.
  Mission ownership is tagged on vehicles and crew groups.
*/
if (!isServer) exitWith {objNull};

params [
    ["_center", [0,0,0], [[]], [2,3]],
    ["_missionId", "", [""]]
];

if (_missionId isEqualTo "") exitWith {objNull};

private _settings = configFile >> "X5_A3XAI_Settings";
private _vehicleClasses = missionNamespace getVariable ["X5AI_enemyVehicleClasses", []];
private _side = missionNamespace getVariable ["X5AI_enemySide", east];

if (_vehicleClasses isEqualTo []) exitWith {
    diag_log format ["[X5 A3XAI] Convoy %1 rejected: no vehicle classes.", _missionId];
    objNull
};

private _roadRange = getNumber (_settings >> "convoyRoadSearchRange");
private _spawnRadius = getNumber (_settings >> "convoySpawnRadius");

private _roads = _center nearRoads (_spawnRadius max _roadRange max 50);

if (_roads isEqualTo []) exitWith {
    diag_log format [
        "[X5 A3XAI] Convoy %1: no suitable starting road found | center %2 | search %3",
        _missionId,
        _center,
        (_spawnRadius max _roadRange max 50)
    ];
    objNull
};

private _startRoad = selectRandom _roads;
private _roadPos = getPosATL _startRoad;

if !([_roadPos] call X5_fnc_isSpawnSafe) exitWith {
    diag_log format ["[X5 A3XAI] Convoy %1: starting road is inside an unsafe area | position %2", _missionId, _roadPos];
    objNull
};
private _route = [_startRoad];

private _previous = objNull;
private _current = _startRoad;

for "_i" from 1 to ((getNumber (_settings >> "convoyRoutePoints")) max 2) do {
    private _connected = roadsConnectedTo _current;

    if (!isNull _previous) then {
        _connected = _connected select {_x != _previous};
    };

    if (_connected isEqualTo []) exitWith {};

    private _next = selectRandom _connected;
    _route pushBack _next;
    _previous = _current;
    _current = _next;
};

if (count _route < 2) exitWith {
    diag_log format ["[X5 A3XAI] Convoy %1: route generation failed.", _missionId];
    objNull
};

private _routePositions = _route apply {getPosATL _x};
private _objects = [];
private _vehicles = [];
private _groups = [];

/*
  Convoys must use mobile land vehicles only.
  Static weapons/turrets can inherit from LandVehicle, so explicitly reject
  StaticWeapon classes and classes that report canMove = 0.
*/
private _mobileVehicleClasses = [];

{
    private _cfg = configFile >> "CfgVehicles" >> _x;

    if (isClass _cfg) then {
        private _isStaticWeapon = _x isKindOf "StaticWeapon";
        private _canMove = if (isNumber (_cfg >> "canMove")) then {
            getNumber (_cfg >> "canMove")
        } else {
            0
        };

        if (!_isStaticWeapon && {_canMove > 0}) then {
            _mobileVehicleClasses pushBack _x;
        } else {
            diag_log format [
                "[X5 A3XAI] Convoy %1: rejected non-mobile vehicle class %2 | StaticWeapon=%3 | canMove=%4",
                _missionId,
                _x,
                _isStaticWeapon,
                _canMove
            ];
        };
    };
} forEach _vehicleClasses;

if (_mobileVehicleClasses isEqualTo []) exitWith {
    diag_log format [
        "[X5 A3XAI] Convoy %1 rejected: no mobile land vehicle classes available.",
        _missionId
    ];
    objNull
};

private _vehicleCount = (getNumber (_settings >> "convoyVehicleCount")) max 1;
_vehicleCount = _vehicleCount min (count _mobileVehicleClasses);

private _spacing = getNumber (_settings >> "convoyVehicleSpacing");

for "_i" from 0 to (_vehicleCount - 1) do {
    private _class = _mobileVehicleClasses select _i;
    if (isClass (configFile >> "CfgVehicles" >> _class)) then {
        private _spawnPos = _routePositions select 0;
        private _spawnDir = getDir _startRoad;

        if (_i > 0) then {
            _spawnPos = (_routePositions select 0) getPos [_spacing * _i, (_spawnDir + 180) mod 360];
        };

        private _vehicle = createVehicle [_class, _spawnPos, [], 0, "NONE"];

        if (!isNull _vehicle) then {
            _vehicle setDir _spawnDir;
            _vehicle setVariable ["X5AI_MissionId", _missionId, true];
            _vehicle setVariable ["X5AI_ConvoyVehicle", true, true];
            _vehicles pushBack _vehicle;

            createVehicleCrew _vehicle;

            private _crew = crew _vehicle;
            private _crewGroup = grpNull;

            if (_crew isNotEqualTo []) then {
                _crewGroup = group (_crew select 0);
                _crewGroup setVariable ["X5AI_MissionId", _missionId, true];
                _crewGroup setVariable ["X5AI_Convoy", true, true];
                _crewGroup setVariable ["X5AI_NoRespawn", true, false];
                _crewGroup setVariable ["X5AI_MissionRole", "CONVOY_ESCORT", true];
                _groups pushBackUnique _crewGroup;

                // Every convoy vehicle follows the same road route.
                {
                    private _wp = _crewGroup addWaypoint [_x, 0];
                    _wp setWaypointType "MOVE";
                    _wp setWaypointBehaviour "SAFE";
                    _wp setWaypointCombatMode "RED";
                    _wp setWaypointSpeed "NORMAL";
                    _wp setWaypointFormation "COLUMN";
                } forEach _routePositions;

                private _cycle = _crewGroup addWaypoint [_routePositions select 0, 0];
                _cycle setWaypointType "CYCLE";
            };
        };
    };
};

if (_groups isEqualTo [] || {_vehicles isEqualTo []}) exitWith {
    {deleteVehicle _x} forEach _vehicles;
    {deleteVehicle _x} forEach _objects;
    objNull
};

private _result = createHashMapFromArray [
    ["position", _routePositions select 0],
    ["route", _routePositions],
    ["groups", _groups],
    ["objects", _objects],
    ["vehicles", _vehicles]
];

diag_log format [
    "[X5 A3XAI] Convoy %1 spawned | vehicles %2 | crew groups %3 | route points %4 | route start %5",
    _missionId,
    count _vehicles,
    count _groups,
    count _routePositions,
    _routePositions select 0
];

_result
