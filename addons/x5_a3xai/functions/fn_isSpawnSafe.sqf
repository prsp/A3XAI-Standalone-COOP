/*
  Returns true if _position is outside configured safe marker areas.
  Supports ELLIPSE and RECTANGLE markers; ICON/unknown markers use a radius.
  Usage: [_position, optionalBuffer] call X5_fnc_isSpawnSafe;
*/
params [
    ["_position", [0,0,0], [[]], [2,3]],
    ["_buffer", missionNamespace getVariable ["X5AI_safeZoneBuffer", 100], [0]]
];

private _markers = missionNamespace getVariable ["X5AI_safeZoneMarkers", []];
private _safe = true;

{
    private _name = _x;
    if (_name in allMapMarkers) then
    {
        private _center = getMarkerPos _name;
        private _shape = markerShape _name;
        private _size = markerSize _name;
        private _dir = markerDir _name;
        private _deltaX = (_position select 0) - (_center select 0);
        private _deltaY = (_position select 1) - (_center select 1);
        private _localX = _deltaX * cos _dir + _deltaY * sin _dir;
        private _localY = -_deltaX * sin _dir + _deltaY * cos _dir;
        private _inside = false;

        switch (_shape) do
        {
            case "ELLIPSE":
            {
                private _rx = (_size select 0) + _buffer;
                private _ry = (_size select 1) + _buffer;
                if (_rx > 0 && {_ry > 0}) then
                {
                    _inside = ((_localX * _localX) / (_rx * _rx) + (_localY * _localY) / (_ry * _ry)) <= 1;
                };
            };
            case "RECTANGLE":
            {
                _inside = (abs _localX <= ((_size select 0) + _buffer)) && {abs _localY <= ((_size select 1) + _buffer)};
            };
            default
            {
                _inside = (_position distance2D _center) <= (((_size select 0) max (_size select 1)) + _buffer);
            };
        };

        if (_inside) exitWith {_safe = false;};
    };
} forEach _markers;

_safe
