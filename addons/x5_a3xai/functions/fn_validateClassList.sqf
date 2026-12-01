/*
  Validates concrete CfgVehicles classnames.

  [classes, kind, allowedFactions, side, label] call X5_fnc_validateClassList
  returns a unique list of usable classnames.

  kind:
    INFANTRY -> CAManBase
    LAND     -> LandVehicle
    AIR      -> Air

  If allowedFactions is empty, faction matching is not enforced. This is used
  for the legacy explicit-class fallback.
*/
params [
    ["_classes", [], [[]]],
    ["_kind", "", [""]],
    ["_allowedFactions", [], [[]]],
    ["_side", east, [east, west, resistance, civilian]],
    ["_label", "Class list", [""]]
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
        if (_x in _result) then
        {
            // Duplicate silently ignored; the first valid occurrence wins.
        }
        else
        {
            private _cfg = configFile >> "CfgVehicles" >> _x;

            if !(isClass _cfg) then
            {
                diag_log format [
                    "[X5 A3XAI] Class validation FAILED | %1 | class=%2 | reason=CfgVehicles entry not found",
                    _label,
                    _x
                ];
            }
            else
            {
                private _scope = if (isNumber (_cfg >> "scope")) then
                {
                    getNumber (_cfg >> "scope")
                }
                else
                {
                    0
                };

                private _kindMatches = switch (_kind) do
                {
                    case "INFANTRY": {_x isKindOf "CAManBase"};
                    case "LAND": {_x isKindOf "LandVehicle"};
                    case "AIR": {_x isKindOf "Air"};
                    default {false};
                };

                private _faction = getText (_cfg >> "faction");
                private _factionMatches = _allowedFactions isEqualTo [] || {_faction in _allowedFactions};

                private _classSide = if (isNumber (_cfg >> "side")) then
                {
                    getNumber (_cfg >> "side")
                }
                else
                {
                    -1
                };

                private _sideMatches = _sideId < 0 || {_classSide < 0} || {_classSide == _sideId};

                if (_scope < 1) then
                {
                    diag_log format [
                        "[X5 A3XAI] Class validation FAILED | %1 | class=%2 | reason=scope<1",
                        _label,
                        _x
                    ];
                }
                else
                {
                    if (!_kindMatches) then
                    {
                        diag_log format [
                            "[X5 A3XAI] Class validation FAILED | %1 | class=%2 | reason=wrong kind (%3)",
                            _label,
                            _x,
                            _kind
                        ];
                    }
                    else
                    {
                        if (!_factionMatches) then
                        {
                            diag_log format [
                                "[X5 A3XAI] Class validation FAILED | %1 | class=%2 | reason=faction mismatch (%3)",
                                _label,
                                _x,
                                _faction
                            ];
                        }
                        else
                        {
                            if (!_sideMatches) then
                            {
                                diag_log format [
                                    "[X5 A3XAI] Class validation FAILED | %1 | class=%2 | reason=side mismatch (expected %3, config %4)",
                                    _label,
                                    _x,
                                    _sideId,
                                    _classSide
                                ];
                            }
                            else
                            {
                                _result pushBack _x;
                            };
                        };
                    };
                };
            };
        };
    };
} forEach _classes;

diag_log format [
    "[X5 A3XAI] Class validation | %1 | requested=%2 | valid=%3",
    _label,
    count _classes,
    count _result
];

_result
