/*
  X5 A3XAI Standalone COOP settings.
  Rebuild the PBO after editing. Classnames require the relevant mods on server.
*/
class X5_A3XAI_Settings
{
    enabled = 1;
    debug = 1;

    safeZoneMarkers[] = {"respawn_west", "respawn_east", "FOB_Main_Safezone"};
    safeZoneBuffer = 100;

    dynamicSpawnsEnabled = 1;
    infantrySpawnRadiusMin = 350;
    infantrySpawnRadiusMax = 900;
    vehicleSpawnRadiusMin = 700;
    vehicleSpawnRadiusMax = 1600;
    airSpawnRadiusMin = 1200;
    airSpawnRadiusMax = 2500;
    maxInfantryGroupsPerPlayer = 3;
    dynamicInfantryMinAI = 6;
    dynamicInfantryMaxAI = 8;
    maxVehicleGroupsPerPlayer = 1;
    vehiclePatrolsEnabled = 1;
    vehiclePatrolCheckInterval = 45;
    vehiclePatrolRadius = 800;
    maxAirGroupsPerPlayer = 1;
    airPatrolsEnabled = 1;
    airPatrolCheckInterval = 45;
    airDespawnDistance = 3000;
    airPatrolRadius = 1800;
    spawnCheckInterval = 45;
    despawnDistance = 1800;
    minPlayersForSpawn = 1;

    // Standalone COOP player detection.
    // The detection scheduler is independent from spawn/despawn intervals.
    playerDetectionEnabled = 1;
    playerDetectionCheckInterval = 5;

    // Detection envelope by managed group type.
    playerDetectionRangeInfantry = 800;
    playerDetectionRangeLand = 1200;
    playerDetectionRangeAir = 2500;

    // Chance is evaluated after the distance/LOS checks.
    // 1.0 = guaranteed detection when other conditions pass.
    playerDetectionChance = 0.85;

    // When enabled, visual detection requires a clear VIEW/FIRE line.
    playerDetectionRequireLOS = 1;

    // Small close-range fallback representing proximity/hearing.
    playerDetectionCloseRange = 75;
    playerDetectionCloseChance = 0.75;

    // Limit expensive LOS tests per group.
    playerDetectionMaxCandidates = 3;

    // Keep last-known target information for this many seconds.
    playerDetectionMemory = 120;

    headlessClientEnabled = 1;
    headlessClientNames[] = {"HC1", "HC2"};
    headlessCheckInterval = 15;
    headlessTransferDelay = 30;
    headlessRebalance = 1;
    headlessMaxGroupsPerClient = 0;

    // Standalone AI group respawn queue.
    respawnCheckInterval = 5;
    respawnInfantryMin = 180;
    respawnInfantryVariance = 120;
    respawnStaticMin = 300;
    respawnStaticVariance = 120;
    respawnLandMin = 300;
    respawnLandVariance = 180;
    respawnAirMin = 420;
    respawnAirVariance = 180;

    staticSpawnsEnabled = 1;
    staticActivationBuffer = 250;
    staticCheckInterval = 30;
    staticRespawnDelay = 300;
    staticSpawnChance = 1.0;
    staticMaxGroupsPerArea = 1;
    staticPatrolMinRadius = 100;
    staticPatrolMaxRadius = 500;

    staticMinAI_capitalCity = 6;
    staticAddAI_capitalCity = 4;
    staticMinAI_city = 4;
    staticAddAI_city = 3;
    staticMinAI_village = 2;
    staticAddAI_village = 2;
    staticMinAI_remoteArea = 2;
    staticAddAI_remoteArea = 1;

    // Dynamic roadblocks. A roadblock is placed on a real road using the
    // ported SHK_pos selector, then populated with managed infantry.
    // Dynamic Mission Framework. Mission Manager is the registry foundation;
    // scheduler/monitor/builder are added in later phases.
    missionSystemEnabled = 1;
    missionMaxActive = 10;
    missionMonitorCheckInterval = 5;

    // Mission Scheduler.
    // The scheduler only selects/registers missions; the Mission Builder
    // is responsible for changing BUILDING -> ACTIVE and spawning content.
    missionSchedulerCheckInterval = 30;
    missionSpawnChance = 1.0;
    missionTypes[] = {"Roadblock", "MilitaryCamp", "Convoy"};
    roadblockMissionTimeout = 1800;
    militaryCampMissionTimeout = 2700;
    convoyMissionTimeout = 2400;
    convoySpawnRadius = 900;
    convoyRoadSearchRange = 300;
    convoyRoutePoints = 8;
    convoyVehicleCount = 3;
    convoyVehicleSpacing = 25;

    // Mission Location System.
    // A candidate must stay outside safe zones, active mission areas,
    // and the immediate player exclusion radius.
    missionLocationMinDistance = 600;
    missionLocationMaxDistance = 2500;
    missionLocationExclusionRadius = 500;
    missionLocationPlayerExclusion = 300;
    missionLocationSearchAttempts = 30;
    missionLocationRoadMode = 0;
    missionLocationRoadSearchRange = 200;
    missionLocationEmptySpaceRange = 50;

    roadblocksEnabled = 1;
    roadblockCheckInterval = 30;
    roadblockActivationRange = 1200;
    roadblockDespawnRange = 1800;
    roadblockMaxPerPlayer = 1;
    roadblockSpawnChance = 0.35;
    roadblockRespawnCooldown = 900;
    roadblockSpawnRadius = 900;
    roadblockRoadSearchRange = 250;
    roadblockPlayerExclusion = 250;
    roadblockSpawnUnitRadius = 35;
    roadblockPatrolRadius = 100;
    roadblockMinAI = 6;
    roadblockMaxAI = 8;
    roadblockBarrierSpacing = 7;
    roadblockBarrierOffset = 0;
    roadblockUseCenterBarrier = 0;
    roadblockBarrierClasses[] = {
        "Land_CncBarrier_F",
        "Land_CncBarrierMedium_F",
        "Land_BarGate_F"
    };

    enemySide = "EAST";

    /*
      Map Profile System.
      The active profile is selected from worldName at server startup.
      Faction discovery converts the profile faction IDs into concrete
      CfgVehicles classnames, so spawn schedulers do not hardcode a map's
      unit/vehicle/air class list.

      Default/Altis/Stratis: Vanilla CSAT (OPF_F)
      Tanoa: CSAT Pacific (OPF_T_F)
      Unknown maps: Default profile
    */
    class X5_A3XAI_MapProfiles
    {
        class Default
        {
            enemySide = "EAST";
            infantryFactions[] = {"OPF_F"};
            vehicleFactions[] = {"OPF_F"};
            airFactions[] = {"OPF_F"};
        };

        class Altis : Default {};
        class Stratis : Default {};

        class Tanoa
        {
            enemySide = "EAST";
            infantryFactions[] = {"OPF_T_F"};
            vehicleFactions[] = {"OPF_T_F"};
            airFactions[] = {"OPF_T_F"};
        };
    };

    // Vanilla CSAT examples; replace/extend with CUP and/or RHS faction classes.
    enemyInfantryClasses[] =
    {
        "O_Soldier_F",
        "O_Soldier_AR_F",
        "O_Soldier_GL_F",
        "O_Soldier_LAT_F",
        "O_medic_F"
    };

    enemyVehicleClasses[] =
    {
        "O_MRAP_02_hmg_F",
        "O_MRAP_02_gmg_F",
        "O_APC_Wheeled_02_rcws_v2_F"
    };

    enemyAirClasses[] =
    {
        "O_Heli_Light_02_dynamicLoadout_F",
        "O_Heli_Attack_02_dynamicLoadout_F"
    };

    // Preserve the equipment authored in each unit's CfgVehicles config.
    useUnitConfigLoadout = 1;

    enableAIHealing = 0;
    enableAIUnconscious = 0;
    generateDeathLoot = 0;
    generateLootCrates = 0;
    awardCurrency = 0;
    awardRespect = 0;
};