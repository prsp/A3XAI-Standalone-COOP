/*
  Delayed DMS-style mission cleanup.
  Objects close to players are left in place and checked again later.
*/
params [
    ["_mission", createHashMap, [createHashMap]],
    ["_completed", true, [true]]
];

private _settings = configFile >> "X5_A3XAI_Settings";
private _cleanupDelay = getNumber (_settings >> "dmsCompletedMissionCleanupTime");

if (_completed && {getNumber (_settings >> "dmsCompletedMissionCleanup") > 0}) then
{
    sleep _cleanupDelay;
};

private _playerLimit = getNumber (_settings >> "dmsCleanupPlayerNearLimit");

private _objects = [];
_objects append (_mission getOrDefault ["objects", []]);
_objects append (_mission getOrDefault ["vehicles", []]);

{
    private _obj = _x;

    if !(isNull _obj) then
    {
        private _nearPlayer = false;

        if (_playerLimit > 0) then
        {
            _nearPlayer = ((allPlayers select {alive _x}) findIf {
                _x distance2D _obj <= _playerLimit
            }) >= 0;
        };

        if (!_nearPlayer) then
        {
            deleteVehicle _obj;
        };
    };
} forEach _objects;

{
    private _group = _x;

    if !(isNull _group) then
    {
        {
            private _unit = _x;

            if !(isNull _unit) then
            {
                private _nearPlayer = false;

                if (_playerLimit > 0) then
                {
                    _nearPlayer = ((allPlayers select {alive _x}) findIf {
                        _x distance2D _unit <= _playerLimit
                    }) >= 0;
                };

                if (!_nearPlayer) then
                {
                    deleteVehicle _unit;
                };
            };
        } forEach (units _group);
    };
} forEach (_mission getOrDefault ["groups", []]);

private _marker = _mission getOrDefault ["marker", ""];
if !(_marker isEqualTo "") then
{
    deleteMarker _marker;
};

true
