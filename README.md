# A3XAI Standalone COOP

Standalone Arma 3 server-side AI addon scaffold derived from [prsp/A3XAI](https://github.com/prsp/A3XAI).

> **Port status:** Stage 1 bootstrap and safe-spawn foundation. Dynamic/static/vehicle/air patrol scheduling is not yet ported or validated. This is not feature-equivalent to upstream.

## Goals
- Remove Exile runtime, database, Pop Tabs, Respect, Territory, trader and loot dependencies.
- Start on the server through CfgFunctions postInit.
- Use mission map markers for safe-zone/spawn exclusion.
- Configure Vanilla, CUP and RHS classnames through settings.
- Never install or overwrite HandleDamage; mission revive remains authoritative.
- Disable self-heal, unconsciousness, death loot and reward systems.

## Build
Pack the contents of `addons/x5_a3xai` to `@X5_A3XAI/addons/x5_a3xai.pbo`, with PBO prefix `x5_a3xai`. Load `@X5_A3XAI` as a server mod.

## Mission configuration
Edit `addons/x5_a3xai/settings.hpp` before packing. Configure safe-zone marker names such as `respawn_west`, `respawn_east`, and `FOB_Main_Safezone`. Configure map profiles and faction IDs there. X5 resolves faction members from CfgVehicles and validates scope, class type, faction, and side before a class is accepted. The legacy explicit infantry/vehicle/air classname arrays remain as validated fallbacks. CUP/RHS classnames are valid when their respective mods are loaded on the server.

## Script API (server only)
```sqf
private _group = [
    east,
    ["O_Soldier_F", "O_Soldier_AR_F", "O_Soldier_GL_F"],
    getMarkerPos "enemy_spawn_01",
    100
] call X5_fnc_spawnInfantryGroup;
```

Returns the group or grpNull. Does not register HandleDamage.

## Attribution and license
Derived from A3XAI by prsp. The upstream repository identifies its license as Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0). Preserve attribution and comply with the upstream license when redistributing derivative source.
