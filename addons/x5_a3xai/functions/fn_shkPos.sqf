/*
  X5 SHK_pos compatibility port.
  Based on the position-selection portion of SHK_pos 0.24 used by A3XAI.
  In: [position/object, distance, direction, water, road, emptySpace]
  Out: position or []
*/
private _params = _this;
if !(_params isEqualType []) then {
    _params = [_params];
};

if (_params isEqualTo []) exitWith {[]};

if ((_params select 0) isEqualType "") exitWith {
    diag_log "[X5 A3XAI] SHK_pos marker mode is not enabled in this compatibility port.";
    []
};

_params call X5_fnc_shkPosGetPos
