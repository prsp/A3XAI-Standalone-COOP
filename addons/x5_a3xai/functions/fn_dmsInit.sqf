/*
  X5 DMS-style dynamic mission bootstrap.
  Server-only. Inspired by DMS timing/monitoring flow, standalone from Exile.
*/
if (!isServer) exitWith {false};
if (missionNamespace getVariable ["X5AI_DMS_Running", false]) exitWith {true};

missionNamespace setVariable ["X5AI_DMS_Running", true];
missionNamespace setVariable ["X5AI_DMS_Missions", []];
missionNamespace setVariable ["X5AI_DMS_MissionCounter", 0];

private _settings = configFile >> "X5_A3XAI_Settings";
private _firstMin = getNumber (_settings >> "dmsFirstMissionDelayMin");
private _firstMax = getNumber (_settings >> "dmsFirstMissionDelayMax");

missionNamespace setVariable [
    "X5AI_DMS_NextSpawnTime",
    diag_tickTime + (_firstMin + random ((_firstMax - _firstMin) max 0))
];

diag_log format [
    "[X5 A3XAI] DMS-style mission system initialized | MaxActive=%1 | FirstSpawn=%2-%3s",
    getNumber (_settings >> "dmsMaxActiveMissions"),
    _firstMin,
    _firstMax
];

[] spawn X5_fnc_dmsScheduler;
[] spawn X5_fnc_dmsMonitor;

true
