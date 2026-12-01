/*
  X5 Mission Builder.
  Server-only mission composition builder.

  The scheduler decides which mission should exist and where.
  The builder owns the actual composition:
    - AI groups
    - mission objects
    - mission vehicles
    - completion metadata

  Current supported mission types:
    - Roadblock

  Build contract:
    BUILDING -> ACTIVE on success.
    BUILDING -> unregistered on failure.
*/
if (!isServer) exitWith {false};

params [
    ["_id", "", [""]]
];

if (_id isEqualTo "") exitWith {false};

private _mission = [_id] call X5_fnc_missionGet;
if (isNil "_mission") exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Builder: mission not found | ID %1",
        _id
    ];
    false
};

private _state = _mission getOrDefault ["state", ""];
if !(_state isEqualTo "BUILDING") exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Builder: build rejected, invalid state | ID %1 | State %2",
        _id,
        _state
    ];
    false
};

private _type = toLower (_mission getOrDefault ["type", ""]);
private _position = _mission getOrDefault ["position", [0,0,0]];
private _groups = [];
private _objects = [];
private _vehicles = [];
private _buildSuccess = false;

switch (_type) do {
    case "militarycamp": {
        private _camp = [
            _position,
            _id
        ] call X5_fnc_spawnMilitaryCamp;

        if (!isNull _camp) then {
            _groups append (_camp getOrDefault ["groups", []]);
            _objects append (_camp getOrDefault ["objects", []]);
            _vehicles append (_camp getOrDefault ["vehicles", []]);

            private _actualPosition = _camp getOrDefault ["position", _position];
            _mission set ["position", _actualPosition];

            _buildSuccess = true;
        };
    };

    case "convoy": {
        private _convoy = [
            _position,
            _id
        ] call X5_fnc_spawnConvoy;

        if (!isNull _convoy) then {
            _groups append (_convoy getOrDefault ["groups", []]);
            _objects append (_convoy getOrDefault ["objects", []]);
            _vehicles append (_convoy getOrDefault ["vehicles", []]);

            private _actualPosition = _convoy getOrDefault ["position", _position];
            _mission set ["position", _actualPosition];

            private _route = _convoy getOrDefault ["route", []];
            _metadata = _mission getOrDefault ["metadata", createHashMap];
            if (_metadata isEqualType createHashMap) then {
                _metadata set ["route", _route];
            };

            _buildSuccess = true;
        };
    };

    case "roadblock": {
        /*
          Reuse the standalone roadblock composition builder.
          The optional mission ID lets the composition remain owned by
          this Mission Manager entry without changing the normal
          roadblock scheduler path.
        */
        private _group = [
            _position,
            format ["%1_RB", _id],
            _id
        ] call X5_fnc_spawnRoadblock;

        if (!isNull _group) then {
            _groups pushBack _group;

            private _ownedObjects = _group getVariable ["X5AI_RoadblockObjects", []];
            {
                if (!isNull _x) then {
                    _objects pushBack _x;
                };
            } forEach _ownedObjects;

            _group setVariable ["X5AI_MissionId", _id, true];
            _group setVariable ["X5AI_NoRespawn", true, false];

            private _actualPosition = _group getVariable ["X5AI_RoadblockPosition", _position];
            _mission set ["position", _actualPosition];

            _buildSuccess = true;
        };
    };

    default {
        diag_log format [
            "[X5 A3XAI] Mission Builder: unsupported mission type | ID %1 | Type %2",
            _id,
            _type
        ];
    };
};

if (!_buildSuccess) exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Builder: build failed | ID %1 | Type %2",
        _id,
        _type
    ];

    [_id] call X5_fnc_missionUnregister;
    false
};

private _metadata = _mission getOrDefault ["metadata", createHashMap];
if !(_metadata isEqualType createHashMap) then {
    _metadata = createHashMap;
};

private _timeoutSetting = switch (_type) do {
    case "militarycamp": { "militaryCampMissionTimeout" };
    case "convoy": { "convoyMissionTimeout" };
    default { "roadblockMissionTimeout" };
};
private _missionTimeout = getNumber (configFile >> "X5_A3XAI_Settings" >> _timeoutSetting);
if (_missionTimeout > 0) then {
    _metadata set ["timeout", _missionTimeout];
};

_metadata set ["completionType", "kill"];
_metadata set ["completionReady", true];
_metadata set ["builderState", "BUILT"];
_metadata set ["builtTime", diag_tickTime];

_mission set ["groups", _groups];
_mission set ["objects", _objects];
_mission set ["vehicles", _vehicles];
_mission set ["metadata", _metadata];
_mission set ["unitsRemaining", ({count units _x} count _groups)];
_mission set ["state", "ACTIVE"];
_mission set ["lastUpdate", diag_tickTime];

private _registry = missionNamespace getVariable ["X5AI_MissionRegistry", objNull];
if (_registry isEqualType createHashMap) then {
    _registry set [_id, _mission];
};

[_id] call X5_fnc_missionMarkerUpdate;

if (getNumber (configFile >> "X5_A3XAI_Settings" >> "debug") > 0) then {
    diag_log format [
        "[X5 A3XAI] Mission built | ID %1 | Type %2 | Groups %3 | Objects %4 | Vehicles %5 | Units %6",
        _id,
        _type,
        count _groups,
        count _objects,
        count _vehicles,
        _mission getOrDefault ["unitsRemaining", 0]
    ];
};

true
