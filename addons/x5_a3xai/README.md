# x5_a3xai addon source

Source root for `x5_a3xai.pbo`. PBO prefix: `x5_a3xai`.

Entrypoint: `X5_fnc_postInit` (server postInit). No Exile classes or runtime calls are required. No `HandleDamage` event handler is registered. A `Killed` handler is added additively to spawned units; existing handlers are not removed.

## Current scope

- Standalone server bootstrap
- Marker-based safe-zone rejection
- Infantry classname configuration
- Unit-config loadout preservation
- Dynamic infantry spawning around active players
- Dynamic land vehicle patrols spawned on roads around active players
- Dynamic helicopter and aircraft patrols around active players
- Air patrol altitude, radius, spawn and despawn controls
- Vehicle crews generated from each vehicle class configuration
- Cyclic road-area patrol waypoints for managed land vehicles
- Static infantry patrols generated from the current world's named areas
- Area-specific infantry counts for capital cities, cities, villages and remote named areas
- Static patrol waypoint cycling
- Standalone COOP player detection with distance, LOS, detection chance and target memory
- Central player-detection scheduler shared by managed infantry, land-vehicle and air groups
- Standalone group cleanup and delayed respawn queue for infantry, land vehicles and air patrols
- Group-local Empty event handling for death-driven respawn scheduling
- Managed-group cleanup without touching mission `HandleDamage` handlers

Static patrol areas are read from `CfgWorlds >> worldName >> Names`, using the map's built-in location metadata. Supported location types are `NameCityCapital`, `NameCity`, `NameVillage` and `NameLocal`.

## Player detection

Player detection is implemented as a separate server-side subsystem so detection is not tied to the spawn interval. The scheduler checks managed X5 groups every configured detection interval.

Detection flow:

1. Build a list of alive human players from `allPlayers`.
2. Exclude Headless Client units and players marked with `X5AI_DynamicIgnore`.
3. Filter candidates by 2D distance.
4. Keep only the nearest configured number of candidates for the expensive LOS stage.
5. Test visual line-of-sight from the AI leader's eye position to the player's eye position.
6. Apply the configured detection chance.
7. If LOS is blocked but the player is inside the close-range envelope, apply the proximity/hearing chance.
8. On a successful detection, reveal the player to the AI group and store:
   - `X5AI_TargetPlayer`
   - `X5AI_TargetLastPos`
   - `X5AI_TargetLastSeen`
   - `X5AI_TargetDetected`
   - `X5AI_TargetVisible`
   - `X5AI_TargetDistance`
   - `X5AI_TargetKnowledge`
9. Last-known target information is retained for the configured memory period before being cleared.

Detection ranges are separated by group type:
- Infantry
- Land vehicle
- Air vehicle

This is deliberately closer to the useful parts of the upstream A3XAI detection model than simply checking distance. Upstream air/UGV detection also combines proximity searches, LOS checks, detection chance and `reveal`; the standalone implementation keeps those concepts while removing Exile-specific reinforcement, radio and Headless Client dependencies.

The detection subsystem does **not** automatically start a chase or overwrite patrol waypoints yet. Its job in this port stage is to provide reliable target acquisition and target memory. Hunting/attack behavior can consume the stored target data in a later subsystem.

### Detection configuration

- `playerDetectionEnabled`
- `playerDetectionCheckInterval`
- `playerDetectionRangeInfantry`
- `playerDetectionRangeLand`
- `playerDetectionRangeAir`
- `playerDetectionChance`
- `playerDetectionRequireLOS`
- `playerDetectionCloseRange`
- `playerDetectionCloseChance`
- `playerDetectionMaxCandidates`
- `playerDetectionMemory`

### Multiplayer / COOP notes

The detection pass runs on the server and considers every alive human player, not only the player who caused a group to spawn. This is important for COOP: an AI group can detect another teammate who enters its detection envelope.

Headless Clients are explicitly excluded from the player target list. This follows Arma's multiplayer distinction where `allPlayers` can include Headless Clients and `isPlayer` can also be true for a connected HC.

No player client code, publicVariable spam, Exile dependency, loot system, currency/respect system or `HandleDamage` handler is used.



## Headless Client AI offloading

The standalone port now supports server-authoritative Headless Client load balancing for X5-managed AI groups.

The implementation uses Arma 3's native group locality system. The server discovers connected HC slots by configured mission object variable names, then uses `setGroupOwner` to move eligible X5-managed groups to the least-loaded HC. Only groups created/marked by X5 are eligible; groups containing players and groups explicitly marked `X5AI_HCKeepServer` are excluded.

Configuration:
- `headlessClientEnabled`
- `headlessClientNames[]`
- `headlessCheckInterval`
- `headlessTransferDelay`
- `headlessRebalance`
- `headlessMaxGroupsPerClient`

Default:
```cpp
headlessClientEnabled = 1;
headlessClientNames[] = {"HC1", "HC2"};
headlessCheckInterval = 15;
headlessTransferDelay = 30;
headlessRebalance = 1;
headlessMaxGroupsPerClient = 0;
```

### Mission setup

Create one playable **Headless Client** slot per HC in Eden and give the slots the exact variable names configured in `headlessClientNames[]`, for example `HC1` and `HC2`.

The HC must be started with Arma's `-client` mode and must be allowed by the dedicated server's `headlessClients[]` configuration. If the HC runs on the same machine/LAN as the server, its address should also be included in `localClient[]` as appropriate.

The HC does not need to run a separate X5 spawning script. X5 continues to spawn and manage AI from the server, then transfers eligible groups to the connected HC after the configured startup delay.

### Distribution model

```text
Dedicated Server
      |
      +-- X5 Spawn / Detection / Respawn
      |
      +-- Managed Group A ----> HC1
      +-- Managed Group B ----> HC2
      +-- Managed Group C ----> HC1
      +-- Managed Group D ----> HC2
```

With `headlessRebalance = 1`, the scheduler chooses the HC with the lowest current X5-managed group count. `headlessMaxGroupsPerClient = 0` means unlimited X5 groups per HC; set a positive value to cap each HC.

When an HC is unavailable, new AI remains on the server. When an HC disconnects, the engine normally returns ownership to the server; the scheduler does not attempt to transfer a group to a nonexistent client.

### Locality rules

The scheduler intentionally does **not** transfer:
- player groups
- non-X5 mission AI
- groups with `X5AI_HCKeepServer = true`
- groups currently waiting in the X5 respawn queue

All locality-sensitive spawn setup is completed before transfer. This is important because `setGroupOwner` changes group locality, and commands that depend on locality may need to be reapplied on the new owner.

This system is a standalone replacement for the upstream A3XAI/Exile HC ownership layer. It does not use Exile HC classes, Exile group ownership, database state, or Exile mission callbacks.

### Important server configuration

The mission PBO alone cannot authorize an HC connection. The dedicated server must allow the HC's IP address in `headlessClients[]`; `localClient[]` is used for the low-latency/unrestricted-bandwidth case described by Bohemia Interactive's HC documentation.

See the official Arma 3 Headless Client documentation for the server/HC startup and `server.cfg` requirements.

## Cleanup and respawn system

The standalone port now has a dedicated cleanup/respawn subsystem replacing the upstream Exile/A3XAI respawn queue.

The flow is:

1. A managed group is created with persistent X5 metadata and an Empty group event handler.
2. Normal cleanup (for example, leaving the dynamic/static activation area) sets X5AI_NoRespawn before deleting the managed units, so despawn does not accidentally create a replacement.
3. When a managed group becomes empty because its AI was killed, the group queues a respawn record instead of being immediately discarded.
4. The queue stores only standalone data: side, unit classes/count, spawn anchor, patrol area, vehicle class, patrol radius and relevant distance limits.
5. After the configured delay, the respawn scheduler checks whether the COOP area is still active.
6. If players are still present, the original patrol type is recreated with the same X5 metadata and patrol behavior. If the area is inactive, the queue entry is discarded and the normal spawn scheduler is allowed to create a new patrol later.

Respawn timing is independently configurable:
- respawnCheckInterval
- respawnInfantryMin / respawnInfantryVariance
- respawnStaticMin / respawnStaticVariance
- respawnLandMin / respawnLandVariance
- respawnAirMin / respawnAirVariance

The implementation deliberately does not use the upstream Exile trigger objects, database state, A3XAI_respawnQueue, Exile ownership, loot or currency systems. It also does not register or remove HandleDamage handlers.

The group-level Empty handler is additive and isolated to X5-created groups. Arma documents Empty as a group event handler, while deleteGroupWhenEmpty can be disabled so the standalone queue has time to capture the group metadata. 

## Land vehicle patrols

Land vehicle patrols are implemented as a standalone replacement for the upstream vehicle-patrol spawn path. The scheduler searches for road positions within the configured spawn radius around active human players, rejects water and configured safe zones, creates the configured LandVehicle, lets Arma generate its config-defined crew, and assigns a cyclic patrol route.

Configuration:
- vehiclePatrolsEnabled
- vehiclePatrolCheckInterval
- vehicleSpawnRadiusMin / vehicleSpawnRadiusMax
- vehiclePatrolRadius
- maxVehicleGroupsPerPlayer
- enemyVehicleClasses[]

The implementation does not use Exile, vehicle loot, currency/respect systems, or HandleDamage. Managed vehicle and crew cleanup is isolated to objects/groups created by X5.

The vehicle class determines the crew generated by createVehicleCrew; therefore CUP/RHS/custom vehicle classes should be paired with the intended faction/crew configuration.

## Air patrols

Air patrols cover helicopter and fixed-wing classes configured in enemyAirClasses[]. The standalone scheduler spawns them around active players, uses the vehicle's config-defined crew, assigns cyclic aerial waypoints, and sets a configurable patrol altitude. Aircraft are treated as Air vehicles; fixed-wing aircraft use a higher patrol altitude than helicopters.

Configuration:
- airPatrolsEnabled
- airPatrolCheckInterval
- airSpawnRadiusMin / airSpawnRadiusMax
- airPatrolRadius
- airDespawnDistance
- maxAirGroupsPerPlayer
- enemyAirClasses[]

No Exile persistence, loot, currency/respect, HandleDamage, or upstream Headless Client ownership logic is used.

## Mission Scheduler

The Mission Scheduler is the server-side producer for the Dynamic Mission Framework.

Responsibilities:
- enforce `missionMaxActive`
- choose a random configured mission type
- choose a valid mission location through the Mission Location System
- register the mission in `BUILDING` state
- hand the registered mission to the Mission Builder

Configuration:
- `missionSchedulerCheckInterval`
- `missionSpawnChance`
- `missionTypes[]`
- `missionMaxActive`

A mission in `BUILDING` counts toward the active mission limit. This prevents multiple scheduler passes from selecting overlapping locations while a composition is still being assembled.

The scheduler does not directly create mission AI or objects.

## Mission Builder

The Mission Builder is the composition layer between the scheduler and the Mission Monitor.

Current flow:

```
Scheduler
    |
    v
BUILDING
    |
    v
Mission Builder
    |
    +-- AI groups
    +-- mission objects
    +-- mission vehicles
    +-- completion metadata
    |
    v
ACTIVE
    |
    v
Mission Monitor
```

Current supported mission type:
- `Roadblock`

For Roadblock missions, the builder reuses the standalone roadblock composition path. The resulting managed infantry group and barrier objects are attached to the Mission Manager registry. The mission group is marked `X5AI_MissionId` and `X5AI_NoRespawn` so the generic infantry respawn queue does not take ownership of mission AI.

The builder sets:
- `groups[]`
- `objects[]`
- `vehicles[]`
- `metadata.completionType`
- `metadata.completionReady`
- `state = "ACTIVE"`

If composition creation fails, the incomplete mission is unregistered instead of being left in `BUILDING`.

Mission cleanup remains a later lifecycle phase; the builder does not delete completed mission content yet.

## Mission Manager

Phase 1 of the standalone Dynamic Mission Framework is now implemented. The Mission Manager provides a server-side registry for mission HashMaps with registration, lookup, field updates, listing, and unregister operations. It does not spawn missions or create markers yet; those belong to the later Monitor, Location, Scheduler, and Builder phases.

The manager stores the common mission state used by future mission types: ID, type, name, position, state, start time, last update, metadata, groups, objects, vehicles, markers, and units remaining.

Configuration:
- `missionSystemEnabled`
- `missionMaxActive`

## Roadblocks

Roadblocks are now implemented as a standalone dynamic subsystem. The scheduler selects a real road position near an active human player through the ported SHK_pos position utility, rejects configured safe zones and positions too close to players, then creates a small roadblock composition and a managed infantry group.

The current roadblock flow is:

1. Pick a random position inside the configured activation radius around a human player.
2. Use X5 SHK_pos road mode to locate the nearest valid road within the configured search range.
3. Reject safe-zone positions and positions inside the player exclusion radius.
4. Align the barrier objects perpendicular to the road.
5. Spawn 6–8 validated armed infantry using the same spawn path as the normal infantry system.
6. Assign a short cyclic patrol around the roadblock.
7. Existing player detection/hunt behavior can operate on the roadblock group because it uses the normal managed-group metadata.
8. Remove the roadblock and its owned objects after players leave the configured despawn range.

Configuration:
- roadblocksEnabled
- roadblockCheckInterval
- roadblockActivationRange
- roadblockDespawnRange
- roadblockMaxPerPlayer
- roadblockSpawnChance
- roadblockRespawnCooldown
- roadblockSpawnRadius
- roadblockRoadSearchRange
- roadblockPlayerExclusion
- roadblockSpawnUnitRadius
- roadblockPatrolRadius
- roadblockMinAI / roadblockMaxAI
- roadblockBarrierSpacing
- roadblockBarrierOffset
- roadblockBarrierClasses[]

The default barrier classes are vanilla Arma 3 objects. They are validated at runtime, so missing optional barrier classes are ignored rather than preventing the AI roadblock from spawning. The roadblock does not enter the generic X5 infantry respawn queue; its lifecycle is owned by the roadblock scheduler.

## Not yet ported

- Hunting/attack behavior that consumes detected player targets
- UAV/UGV patrol systems
- Full upstream trigger/blacklist respawn semantics
- Headless Client ownership transfer
- Remaining upstream random/custom spawn systems
