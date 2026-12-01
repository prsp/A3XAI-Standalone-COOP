/*
  Validates faction IDs used by a map profile.

  [factionIds, side, profileName] call X5_fnc_validateFactionList
  returns only faction IDs that exist in CfgFactionClasses and match the
  requested Arma side.

  No mission state is changed by this function.
*/
params [
    ["_factions", [], [[]]],
    ["_side", east, [east, west, resistance, civilian]],
    ["_profileName", "Unknown", [""]]
];

private _result = [];
private _sideId = switch (_side) do
{
    case west: {1};
    case east: {0};
    case resistance: {2};
    case civilian: {3};
    default {-1};
};

{
    if (_x isEqualType "" && {_x != ""}) then
    {
        if !(_x in _result) then
        {
            private _cfg = configFile >> "CfgFactionClasses" >> _x;

            if !(isClass _cfg) then
            {
                diag_log format [
                    "[X5 A3XAI] Faction validation FAILED | profile=%1 | faction=%2 | reason=CfgFactionClasses entry not found",
                    _profileName,
                    _x
                ];
            }
            else
            {
                private _cfgSide = if (isNumber (_cfg >> "side")) then
                {
                    getNumber (_cfg >> "side")
                }
                else
                {
                    -1
                };

                if (_sideId >= 0 && {_cfgSide >= 0} && {_cfgSide != _sideId}) then
                {
                    diag_log format [
                        "[X5 A3XAI] Faction validation FAILED | profile=%1 | faction=%2 | reason=side mismatch (expected %3, config %4)",
                        _profileName,
                        _x,
                        _sideId,
                        _cfgSide
                    ];
                }
                else
                {
                    _result pushBack _x;
                };
            };
        };
    };
} forEach _factions;

diag_log format [
    "[X5 A3XAI] Faction validation | profile=%1 | requested=%2 | valid=%3",
    _profileName,
    count _factions,
    count _result
];

_result
