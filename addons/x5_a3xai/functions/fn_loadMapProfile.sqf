/*
  Loads the active world profile and resolves configured faction IDs into
  concrete CfgVehicles classnames.

  Server-only. Safe to call more than once; the result is cached in
  missionNamespace for the lifetime of the mission.
*/
if (!isServer) exitWith {false};

if (missionNamespace getVariable ["X5AI_MapProfileLoaded", false]) exitWith {true};

private _settings = configFile >> "X5_A3XAI_Settings";
private _profiles = _settings >> "X5_A3XAI_MapProfiles";

if !(isClass _profiles) exitWith
{
    diag_log "[X5 A3XAI] ERROR: X5_A3XAI_MapProfiles config class not found.";
    false
};

private _world = worldName;
private _profile = _profiles >> _world;
private _profileName = _world;

if !(isClass _profile) then
{
    _profile = _profiles >> "Default";
    _profileName = "Default";
};

if !(isClass _profile) exitWith
{
    diag_log format [
        "[X5 A3XAI] ERROR: No map profile for world %1 and no Default profile.",
        _world
    ];
    false
};

private _sideName = toUpper (getText (_profile >> "enemySide"));
private _enemySide = switch (_sideName) do
{
    case "WEST": {west};
    case "INDEPENDENT": {resistance};
    case "RESISTANCE": {resistance};
    case "CIVILIAN": {civilian};
    default {east};
};

private _infantryFactions = getArray (_profile >> "infantryFactions");
private _vehicleFactions = getArray (_profile >> "vehicleFactions");
private _airFactions = getArray (_profile >> "airFactions");

private _allFactions = [];
{
    _allFactions append _x;
} forEach [_infantryFactions, _vehicleFactions, _airFactions];

private _validatedFactions = [_allFactions, _enemySide, _profileName] call X5_fnc_validateFactionList;

private _filterFactions =
{
    params ["_list", "_valid"];
    _list select {_x in _valid}
};

_infantryFactions = [_infantryFactions, _validatedFactions] call _filterFactions;
_vehicleFactions = [_vehicleFactions, _validatedFactions] call _filterFactions;
_airFactions = [_airFactions, _validatedFactions] call _filterFactions;

private _resolveFactions =
{
    params [
        ["_factions", [], [[]]],
        ["_kind", "", [""]]
    ];

    if (_factions isEqualTo []) exitWith {[]};

    private _result = [];

    {
        private _cfg = _x;
        private _className = configName _cfg;
        private _faction = getText (_cfg >> "faction");

        if (
            _faction in _factions &&
            {(getNumber (_cfg >> "scope")) >= 1}
        ) then
        {
            private _kindMatches = switch (_kind) do
            {
                case "INFANTRY": {_className isKindOf "CAManBase"};
                case "LAND": {_className isKindOf "LandVehicle"};
                case "AIR": {_className isKindOf "Air"};
                default {false};
            };

            if (_kindMatches) then
            {
                _result pushBack _className;
            };
        };
    } forEach (
        "true" configClasses (configFile >> "CfgVehicles")
    );

    _result
};

private _infantryClasses = [_infantryFactions, "INFANTRY"] call _resolveFactions;
private _vehicleClasses = [_vehicleFactions, "LAND"] call _resolveFactions;
private _airClasses = [_airFactions, "AIR"] call _resolveFactions;

_infantryClasses = [
    _infantryClasses,
    "INFANTRY",
    _infantryFactions,
    _enemySide,
    "Map profile infantry"
] call X5_fnc_validateClassList;

_vehicleClasses = [
    _vehicleClasses,
    "LAND",
    _vehicleFactions,
    _enemySide,
    "Map profile land vehicles"
] call X5_fnc_validateClassList;

_airClasses = [
    _airClasses,
    "AIR",
    _airFactions,
    _enemySide,
    "Map profile air"
] call X5_fnc_validateClassList;

// Infantry must be armed. Exclude civilian/support/unarmed CAManBase classes
// discovered inside a faction. A firearm/launcher is identified from CfgWeapons
// type 1 (primary), 2 (handgun), or 4 (launcher).
private _filterArmedInfantry =
{
    params ["_classes"];

    _classes select {
        private _cfg = configFile >> "CfgVehicles" >> _x;
        private _weapons = getArray (_cfg >> "weapons");
        if (_weapons isEqualTo []) then
        {
            _weapons = getArray (_cfg >> "respawnWeapons");
        };

        private _hasFirearm = false;
        {
            private _weaponCfg = configFile >> "CfgWeapons" >> _x;
            if (isClass _weaponCfg) then
            {
                private _type = getNumber (_weaponCfg >> "type");
                if (_type in [1, 2, 4]) exitWith {_hasFirearm = true;};
            };
        } forEach _weapons;

        if (!_hasFirearm) then
        {
            diag_log format [
                "[X5 A3XAI] Infantry class rejected | class=%1 | reason=no firearm/launcher",
                _x
            ];
        };

        _hasFirearm
    }
};

_infantryClasses = [_infantryClasses] call _filterArmedInfantry;

// Preserve the legacy explicit class arrays as a validated safety fallback
// if a profile faction is unavailable because its addon is not loaded.
if (_infantryClasses isEqualTo []) then
{
    _infantryClasses = [
        getArray (_settings >> "enemyInfantryClasses"),
        "INFANTRY",
        [],
        _enemySide,
        "Legacy infantry fallback"
    ] call X5_fnc_validateClassList;
    _infantryClasses = [_infantryClasses] call _filterArmedInfantry;
};

if (_vehicleClasses isEqualTo []) then
{
    _vehicleClasses = [
        getArray (_settings >> "enemyVehicleClasses"),
        "LAND",
        [],
        _enemySide,
        "Legacy land vehicle fallback"
    ] call X5_fnc_validateClassList;
};

if (_airClasses isEqualTo []) then
{
    _airClasses = [
        getArray (_settings >> "enemyAirClasses"),
        "AIR",
        [],
        _enemySide,
        "Legacy air fallback"
    ] call X5_fnc_validateClassList;
};

missionNamespace setVariable ["X5AI_ActiveMapProfile", _profileName, true];
missionNamespace setVariable ["X5AI_MapWorldName", _world, true];
missionNamespace setVariable ["X5AI_enemySide", _enemySide, true];
missionNamespace setVariable ["X5AI_enemyInfantryFactions", _infantryFactions, true];
missionNamespace setVariable ["X5AI_enemyVehicleFactions", _vehicleFactions, true];
missionNamespace setVariable ["X5AI_enemyAirFactions", _airFactions, true];
missionNamespace setVariable ["X5AI_ValidatedFactionList", _validatedFactions, true];
missionNamespace setVariable ["X5AI_enemyInfantryClasses", _infantryClasses, true];
missionNamespace setVariable ["X5AI_enemyVehicleClasses", _vehicleClasses, true];
missionNamespace setVariable ["X5AI_enemyAirClasses", _airClasses, true];
missionNamespace setVariable ["X5AI_MapProfileLoaded", true, false];

diag_log format [
    "[X5 A3XAI] Map Profile | world=%1 | profile=%2 | side=%3 | infantry=%4 | land=%5 | air=%6",
    _world,
    _profileName,
    _sideName,
    count _infantryClasses,
    count _vehicleClasses,
    count _airClasses
];

true
