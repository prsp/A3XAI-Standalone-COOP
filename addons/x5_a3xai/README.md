# x5_a3xai addon source

Source root for `x5_a3xai.pbo`. PBO prefix: `x5_a3xai`.

Entrypoint: `X5_fnc_postInit` (server postInit). No Exile classes or runtime calls are required. No `HandleDamage` event handler is registered. A `Killed` handler is added additively to spawned units; existing handlers are not removed.

## Current scope

- Standalone server bootstrap
- Marker-based safe-zone rejection
- Infantry classname configuration
- Unit-config loadout preservation
- Dynamic infantry spawning around active players
- Static infantry patrols generated from the current world's named areas
- Area-specific infantry counts for capital cities, cities, villages and remote named areas
- Static patrol waypoint cycling
- Managed-group cleanup without touching mission `HandleDamage` handlers

Static patrol areas are read from `CfgWorlds >> worldName >> Names`, using the map's built-in location metadata. Supported location types are `NameCityCapital`, `NameCity`, `NameVillage` and `NameLocal`.

## Not yet ported

- Upstream vehicle patrol system
- Air/UAV/UGV patrol systems
- Full upstream respawn queue behavior
- Headless Client ownership transfer
- Remaining upstream random/custom spawn systems
