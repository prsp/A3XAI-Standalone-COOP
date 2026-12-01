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

    // X5 Notification system.
    // Used for global mission announcements; no Exile notification dependency.
    x5NotificationEnabled = 1;
    x5NotificationDuration = 6;
    x5NotificationShowGrid = 1;
    x5NotificationShowType = 1;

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

    // DMS-style dynamic mission system.
    dmsEnabled = 1;
    dmsDebug = 1;
    dmsMaxActiveMissions = 3;
    dmsFirstMissionDelayMin = 10;
    dmsFirstMissionDelayMax = 10;
    dmsTimeBetweenMissionsMin = 600;
    dmsTimeBetweenMissionsMax = 900;
    dmsMissionTimeoutMin = 900;
    dmsMissionTimeoutMax = 1800;
    dmsMissionTimeoutResetRange = 1500;
    dmsMissionTimeoutResetFrequency = 180;
    dmsResetMissionTimeoutOnKill = 1;
    dmsMinPlayerCount = 1;
    dmsMinServerFPS = 5;
    dmsPlayerNearBlacklist = 0;
    dmsMissionNearBlacklist = 2500;
    dmsWaterNearBlacklist = 0;
    dmsMinSurfaceNormal = 0.75;
    dmsMapBorder = 250;
    dmsFindSafePosAttempts = 100;
    dmsThrottleBlacklists = 1;
    dmsAttemptsUntilThrottle = 15;
    dmsThrottleCoefficient = 0.9;
    dmsMinThrottledDistance = 500;
    dmsCompletedMissionCleanup = 1;
    dmsCompletedMissionCleanupTime = 3600;
    dmsCleanupPlayerNearLimit = 20;
    dmsMissionMarkerEnabled = 1;
    dmsMissionMarkerShowAICount = 1;
    dmsMissionTypes[] = {"MilitaryCamp"};

    /*
      DMS-style map-specific mission position settings.
      Values are derived from the DMS map configuration concept.
      X/Y borders are used instead of a single generic worldSize border.
    */
    class X5_A3XAI_DMS_MapConfigs
    {
        class Default
        {
            minX = 250;
            maxX = 250;
            minY = 250;
            maxY = 250;
            minSurfaceNormal = 0.90;
            playerNearBlacklist = 2000;
            missionNearBlacklist = 2500;
            waterNearBlacklist = 500;
        };

        class Altis : Default
        {
            minX = 2000;
            maxX = 2250;
            minY = 5000;
            maxY = 5200;
            minSurfaceNormal = 0.95;
        };

        class Stratis : Default
        {
            minX = 1000;
            maxX = 1000;
            minY = 1000;
            maxY = 1000;
            minSurfaceNormal = 0.90;
        };

        class Tanoa : Default
        {
            minX = 1300;
            maxX = 800;
            minY = 1500;
            maxY = 1900;
            minSurfaceNormal = 0.80;
        };
    };

    // Legacy mission framework intentionally disabled; DMS-style system owns mission spawning.
    missionSystemEnabled = 0;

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