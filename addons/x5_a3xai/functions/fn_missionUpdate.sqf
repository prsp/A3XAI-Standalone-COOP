/*
  Update fields on a registered X5 mission.

  In:
    [mission ID, [key, value, key, value, ...]]

  Out:
    mission HashMap or objNull
*/
if (!isServer) exitWith {objNull};

params [
    ["_id", "", [""]],
    ["_updates", [], [[]]]
];

private _mission = [_id] call X5_fnc_missionGet;
if (isNil "_mission") exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Manager: update rejected, mission not found | %1",
        _id
    ];
    objNull
};

if ((count _updates) % 2 != 0) exitWith {
    diag_log format [
        "[X5 A3XAI] Mission Manager: update rejected, odd key/value count | %1",
        _id
    ];
    objNull
};

for "_i" from 0 to ((count _updates) - 2) step 2 do {
    _mission set [
        _updates select _i,
        _updates select (_i + 1)
    ];
};

_mission set ["lastUpdate", diag_tickTime];

private _registry = missionNamespace getVariable ["X5AI_MissionRegistry", objNull];
_registry set [_id, _mission];

_mission
