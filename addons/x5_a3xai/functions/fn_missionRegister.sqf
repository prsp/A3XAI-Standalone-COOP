/*
  Register one mission in the X5 Mission Manager.

  In:
    [
      id,
      type,
      name,
      position,
      [key, value, key, value, ...] or HashMap metadata
    ]

  Out:
    mission HashMap or objNull on failure.

  Stored fields:
    id, type, name, position, state, startTime, lastUpdate,
    metadata, groups, objects, vehicles, markers, unitsRemaining
*/
if (!isServer) exitWith {objNull};

params [
    ["_id", "", [""]],
    ["_type", "", [""]],
    ["_name", "", [""]],
    ["_position", [0,0,0], [[]], [2,3]],
    ["_metadata", createHashMap, [createHashMap, []]]
];

if (_id isEqualTo "") exitWith {
    diag_log "[X5 A3XAI] Mission Manager: register rejected, empty mission ID.";
    objNull
};

if (_type isEqualTo "") exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Manager: register rejected, empty type | ID %1",
        _id
    ];
    objNull
};

if (_name isEqualTo "") then {
    _name = _type;
};

private _registry = missionNamespace getVariable ["X5AI_MissionRegistry", objNull];
if !(_registry isEqualType createHashMap) exitWith {
    diag_log "[X5 A3XAI] Mission Manager: registry is not initialized.";
    objNull
};

if (!isNil {_registry get _id}) exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Manager: duplicate mission ID rejected | %1",
        _id
    ];
    objNull
};

private _meta = createHashMap;

if (_metadata isEqualType createHashMap) then {
    {
        _meta set [_x, _metadata get _x];
    } forEach keys _metadata;
} else {
    if (_metadata isEqualType []) then {
        private _pairCount = floor ((count _metadata) / 2);

        for "_i" from 0 to (_pairCount - 1) do {
            private _keyIndex = _i * 2;
            _meta set [
                _metadata select _keyIndex,
                _metadata select (_keyIndex + 1)
            ];
        };
    };
};

private _mission = createHashMapFromArray [
    ["id", _id],
    ["type", _type],
    ["name", _name],
    ["position", _position],
    ["state", "ACTIVE"],
    ["startTime", diag_tickTime],
    ["lastUpdate", diag_tickTime],
    ["metadata", _meta],
    ["groups", []],
    ["objects", []],
    ["vehicles", []],
    ["markers", []],
    ["markerName", ""],
    ["markerEnabled", true],
    ["unitsRemaining", 0],
    ["completionReady", false]
];

_registry set [_id, _mission];

if (getNumber (configFile >> "X5_A3XAI_Settings" >> "debug") > 0) then {
    diag_log format [
        "[X5 A3XAI] Mission registered | ID %1 | Type %2 | Name %3 | Pos %4",
        _id,
        _type,
        _name,
        _position
    ];
};

_mission
