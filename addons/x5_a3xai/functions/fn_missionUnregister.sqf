/*
  Remove one mission from the X5 Mission Manager.

  Cleanup of spawned groups/objects is intentionally not performed here.
  The future Mission Monitor/Builder owns lifecycle cleanup.

  In: mission ID
  Out: true/false
*/
if (!isServer) exitWith {false};

params [
    ["_id", "", [""]]
];

private _registry = missionNamespace getVariable ["X5AI_MissionRegistry", objNull];
if !(_registry isEqualType createHashMap) exitWith {false};

if (isNil {_registry get _id}) exitWith {false};

_registry deleteAt _id;

if (getNumber (configFile >> "X5_A3XAI_Settings" >> "debug") > 0) then {
    diag_log format [
        "[X5 A3XAI] Mission unregistered | ID %1",
        _id
    ];
};

true
