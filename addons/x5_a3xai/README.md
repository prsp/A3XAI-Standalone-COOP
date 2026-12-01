# x5_a3xai addon source

Source root for `x5_a3xai.pbo`. PBO prefix: `x5_a3xai`.

Entrypoint: `X5_fnc_postInit` (server postInit). No Exile classes or runtime calls are required. No `HandleDamage` event handler is registered. A `Killed` handler is added additively to spawned units; existing handlers are not removed.

Current scope: standalone bootstrap, marker-based safe-zone rejection, faction classname settings, preserving the unit-config loadout, and a basic infantry group spawn helper.

Not yet ported: upstream dynamic/static spawn managers, patrol scheduler, vehicle/air patrol logic, full respawn/cleanup lifecycle and Headless Client ownership transfer.
