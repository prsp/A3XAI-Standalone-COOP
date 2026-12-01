#include "settings.hpp"

class CfgPatches
{
    class X5_A3XAI_Standalone
    {
        name = "X5 A3XAI Standalone COOP";
        author = "X5XFiRE";
        url = "https://github.com/prsp/A3XAI-Standalone-COOP";
        requiredVersion = 2.10;
        requiredAddons[] = {"A3_Data_F"};
        units[] = {};
        weapons[] = {};
        version = "0.9.3";
    };
};

class CfgFunctions
{
    class X5
    {
        tag = "X5";
        class A3XAI
        {
            file = "\x5_a3xai\functions";
            class postInit
            {
                postInit = 1;
            };
            class isSpawnSafe {};
            class loadMapProfile {};
            class validateFactionList {};
            class validateClassList {};
            class applyLoadout {};
            class spawnInfantryGroup {};
            class cleanupGroup {};
            class dynamicInfantryScheduler {};
            class staticPatrolScheduler {};
            class staticPatrolWaypoints {};
            class infantryPatrolWaypoints {};
            class infantryHunt {};
            class spawnLandVehiclePatrol {};
            class cleanupLandVehiclePatrol {};
            class landVehiclePatrolScheduler {};
            class spawnAirVehiclePatrol {};
            class cleanupAirVehiclePatrol {};
            class airVehiclePatrolScheduler {};
            class playerDetection {};
            class playerDetectionScheduler {};
            class queueRespawn {};
            class respawnScheduler {};
            class getHeadlessClients {};
            class headlessClientScheduler {};
            class shkPos {};
            class shkPosGetPos {};
            class shkPosGetPosCore {};
            class missionManagerInit {};
            class missionRegister {};
            class missionGet {};
            class missionUpdate {};
            class missionUnregister {};
            class missionList {};
            class missionMonitor {};
            class missionMarkerCreate {};
            class missionMarkerUpdate {};
            class missionMarkerRemove {};
            class missionLocationIsClear {};
            class missionLocationFind {};
            class missionScheduler {};
            class missionBuilder {};
            class spawnMilitaryCamp {};
            class spawnConvoy {};
            class spawnRoadblock {};
            class cleanupRoadblock {};
            class roadblockScheduler {};

        };
    };
};