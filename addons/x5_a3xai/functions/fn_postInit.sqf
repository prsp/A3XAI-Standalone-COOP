/*
  Server-only postInit. No Exile bootstrap or mission signal is required.
*/
if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5_A3XAI_initialized", false]) exitWith {};
missionNamespace setVariable ["X5_A3XAI_initialized", true];

private _settings = configFile >> "X5_A3XAI_Settings";
if !(isClass _settings) exitWith
{
    diag_log "[X5 A3XAI] ERROR: X5_A3XAI_Settings config class not found.";
};

missionNamespace setVariable ["X5AI_safeZoneMarkers", getArray (_settings >> "safeZoneMarkers")];
missionNamespace setVariable ["X5AI_safeZoneBuffer", getNumber (_settings >> "safeZoneBuffer")];
missionNamespace setVariable ["X5AI_enemyInfantryClasses", getArray (_settings >> "enemyInfantryClasses")];
missionNamespace setVariable ["X5AI_enemyVehicleClasses", getArray (_settings >> "enemyVehicleClasses")];
missionNamespace setVariable ["X5AI_enemyAirClasses", getArray (_settings >> "enemyAirClasses")];

private _missionSystemEnabled = getNumber (_settings >> "missionSystemEnabled");

private _profileLoaded = [] call X5_fnc_loadMapProfile;
if (!_profileLoaded) exitWith
{
    diag_log "[X5 A3XAI] ERROR: Map Profile System failed to initialize.";
};

if (_missionSystemEnabled > 0) then {
    [] call X5_fnc_missionManagerInit;
    [] spawn X5_fnc_missionMonitor;
    [] spawn X5_fnc_missionScheduler;
};

[] spawn X5_fnc_dynamicInfantryScheduler;
[] spawn X5_fnc_staticPatrolScheduler;
[] spawn X5_fnc_landVehiclePatrolScheduler;
[] spawn X5_fnc_airVehiclePatrolScheduler;
[] spawn X5_fnc_playerDetectionScheduler;
[] spawn X5_fnc_respawnScheduler;
[] spawn X5_fnc_headlessClientScheduler;
[] spawn X5_fnc_roadblockScheduler;

diag_log format [
    "[X5 A3XAI] Standalone bootstrap v0.9.3 | Safe markers: %1 | Infantry: %2 | Vehicles: %3 | Air: %4 | Player detection: %5 | Respawn: %6",
    missionNamespace getVariable ["X5AI_safeZoneMarkers", []],
    count (missionNamespace getVariable ["X5AI_enemyInfantryClasses", []]),
    count (missionNamespace getVariable ["X5AI_enemyVehicleClasses", []]),
    count (missionNamespace getVariable ["X5AI_enemyAirClasses", []]),
    getNumber (_settings >> "playerDetectionEnabled"),
    getNumber (_settings >> "respawnCheckInterval")
];
true