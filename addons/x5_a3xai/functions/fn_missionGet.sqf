/*
  Get one registered X5 mission.
  In: mission ID
  Out: mission HashMap or objNull
*/
if (!isServer) exitWith {objNull};

params [
    ["_id", "", [""]]
];

private _registry = missionNamespace getVariable ["X5AI_MissionRegistry", objNull];
if !(_registry isEqualType createHashMap) exitWith {objNull};

private _mission = _registry get _id;
if (isNil "_mission") exitWith {objNull};

_mission
