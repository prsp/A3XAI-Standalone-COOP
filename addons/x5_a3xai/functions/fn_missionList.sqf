/*
  Return all currently registered X5 missions.
  In: none
  Out: array of mission HashMaps
*/
if (!isServer) exitWith {[]};

private _registry = missionNamespace getVariable ["X5AI_MissionRegistry", objNull];
if !(_registry isEqualType createHashMap) exitWith {[]};

values _registry
