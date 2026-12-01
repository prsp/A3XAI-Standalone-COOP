/*
  DMS-style mission dispatcher.

  This is deliberately small: the scheduler/monitor are generic and
  compositions are isolated in their own mission functions.
*/
params [
    ["_missionId", "", [""]],
    ["_missionType", "", [""]],
    ["_position", [0,0,0], [[]], [2,3]]
];

switch (toLower _missionType) do
{
    case "militarycamp":
    {
        private _camp = [_position, _missionId] call X5_fnc_spawnMilitaryCamp;

        if !(_camp isEqualType createHashMap) exitWith
        {
            objNull
        };

        private _mission = createHashMapFromArray [
            ["id", _missionId],
            ["type", "MilitaryCamp"],
            ["name", "Military Camp"],
            ["position", _camp getOrDefault ["position", _position]],
            ["startTime", diag_tickTime],
            ["timeout", getNumber (configFile >> "X5_A3XAI_Settings" >> "dmsMissionTimeoutMin") + random (
                (
                    getNumber (configFile >> "X5_A3XAI_Settings" >> "dmsMissionTimeoutMax")
                    - getNumber (configFile >> "X5_A3XAI_Settings" >> "dmsMissionTimeoutMin")
                ) max 0
            )],
            ["lastActivity", diag_tickTime],
            ["groups", _camp getOrDefault ["groups", []]],
            ["objects", _camp getOrDefault ["objects", []]],
            ["vehicles", _camp getOrDefault ["vehicles", []]],
            ["previousAI", 0]
        ];

        _mission
    };

    default
    {
        diag_log format [
            "[X5 A3XAI] DMS mission type not implemented: %1",
            _missionType
        ];
        objNull
    };
};
