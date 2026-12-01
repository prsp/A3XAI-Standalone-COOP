/*
  X5 Mission Manager initialization.
  Creates the server-side registry used by all mission types.
*/
if (!isServer) exitWith {false};

if (missionNamespace getVariable ["X5AI_MissionRegistryInitialized", false]) exitWith {
    true
};

missionNamespace setVariable ["X5AI_MissionRegistry", createHashMap, false];
missionNamespace setVariable ["X5AI_MissionRegistryInitialized", true, false];

diag_log "[X5 A3XAI] Mission Manager initialized.";
true
