/*
  X5 A3XAI standalone Headless Client load balancer.

  Server authoritative:
  - discovers configured HC slots
  - transfers only X5-managed AI groups
  - never transfers groups containing players
  - never touches non-X5 mission AI
  - balances by current X5 group count
  - naturally falls back to server when an HC disconnects

  Important: setGroupOwner is server-only. It changes ownership of the
  group and all its units. Locality-sensitive setup is therefore completed
  before a group is handed to an HC.

  No Exile dependency and no HandleDamage manipulation.
*/
if (!isServer) exitWith {};
if (missionNamespace getVariable ["X5AI_HeadlessSchedulerRunning", false]) exitWith {};

missionNamespace setVariable ["X5AI_HeadlessSchedulerRunning", true];

private _settings = configFile >> "X5_A3XAI_Settings";
private _enabled = getNumber (_settings >> "headlessClientEnabled");
private _interval = (getNumber (_settings >> "headlessCheckInterval")) max 5;
private _transferDelay = (getNumber (_settings >> "headlessTransferDelay")) max 0;
private _rebalance = getNumber (_settings >> "headlessRebalance");
private _maxGroups = getNumber (_settings >> "headlessMaxGroupsPerClient");
private _debug = getNumber (_settings >> "debug");

if (_enabled <= 0) exitWith
{
    missionNamespace setVariable ["X5AI_HeadlessSchedulerRunning", false];
};

diag_log format [
    "[X5 A3XAI] Headless Client scheduler started | interval=%1s transferDelay=%2s rebalance=%3",
    _interval,
    _transferDelay,
    _rebalance
];

sleep _transferDelay;

while {missionNamespace getVariable ["X5AI_HeadlessSchedulerRunning", true]} do
{
    private _hcs = [] call X5_fnc_getHeadlessClients;

    if !(_hcs isEqualTo []) then
    {
        private _eligible = allGroups select {
            _x getVariable ["X5AI_ManagedGroup", false] &&
            {(count units _x) > 0} &&
            {!(_x getVariable ["X5AI_RespawnQueued", false])} &&
            {!(_x getVariable ["X5AI_HCKeepServer", false])} &&
            {(units _x findIf {isPlayer _x}) < 0}
        };

        // Transfer server-local managed groups first.
        private _serverGroups = _eligible select {
            (groupOwner _x) == 2
        };

        if (_rebalance > 0) then
        {
            private _hcLoads = [];

            {
                _hcLoads pushBack [owner _x, 0];
            } forEach _hcs;

            {
                private _hcOwner = groupOwner _x;
                private _idx = _hcLoads findIf {(_x select 0) isEqualTo _hcOwner};

                if (_idx >= 0) then
                {
                    private _entry = _hcLoads select _idx;
                    _entry set [1, (_entry select 1) + 1];
                    _hcLoads set [_idx, _entry];
                };
            } forEach _eligible;

            {
                private _group = _x;

                if (_hcLoads isEqualTo []) then
                {
                    break;
                };

                private _targetIndex = 0;
                private _targetLoad = (_hcLoads select 0) select 1;

                for "_i" from 1 to ((count _hcLoads) - 1) do
                {
                    private _load = (_hcLoads select _i) select 1;
                    if (_load < _targetLoad) then
                    {
                        _targetIndex = _i;
                        _targetLoad = _load;
                    };
                };

                private _targetOwner = (_hcLoads select _targetIndex) select 0;

                if (
                    (groupOwner _group) == 2 &&
                    {(_maxGroups <= 0) || {_targetLoad < _maxGroups}}
                ) then
                {
                    private _changed = _group setGroupOwner _targetOwner;

                    if (_changed) then
                    {
                        private _entry = _hcLoads select _targetIndex;
                        _entry set [1, (_entry select 1) + 1];
                        _hcLoads set [_targetIndex, _entry];

                        if (_debug > 0) then
                        {
                            diag_log format [
                                "[X5 A3XAI] HC transfer | group=%1 owner=%2 units=%3",
                                _group,
                                _targetOwner,
                                count units _group
                            ];
                        };

                        // Avoid transferring many groups in one scheduler tick.
                        sleep 0.5;
                    };
                };
            } forEach _serverGroups;
        }
        else
        {
            private _index = 0;

            {
                if ((count _hcs) > 0) then
                {
                    private _hc = _hcs select (_index mod (count _hcs));
                    private _targetOwner = owner _hc;

                    if (
                        ((groupOwner _x) == 2) &&
                        {(_maxGroups <= 0) || {
                            ({groupOwner _y == _targetOwner} count _eligible) < _maxGroups
                        }}
                    ) then
                    {
                        private _changed = _x setGroupOwner _targetOwner;

                        if (_changed && {_debug > 0}) then
                        {
                            diag_log format [
                                "[X5 A3XAI] HC transfer | group=%1 owner=%2 units=%3",
                                _x,
                                _targetOwner,
                                count units _x
                            ];
                        };

                        _index = _index + 1;
                        sleep 0.5;
                    };
                };
            } forEach _serverGroups;
        };

        // HC disconnect recovery:
        // groups whose owner is no longer one of the connected HC owners
        // should be available on the server again. Do not force-transfer
        // groups that are still owned by a live HC.
        private _hcOwners = _hcs apply {owner _x};

        {
            if (
                (groupOwner _x) != 2 &&
                {!(groupOwner _x in _hcOwners)} &&
                {(count units _x) > 0}
            ) then
            {
                // The engine normally returns locality to the server when
                // the owner disappears. This branch is deliberately
                // diagnostic only; setGroupOwner cannot target a nonexistent
                // client.
                if (_debug > 0) then
                {
                    diag_log format [
                        "[X5 A3XAI] Managed group %1 currently has owner %2; no matching configured HC is connected.",
                        _x,
                        groupOwner _x
                    ];
                };
            };
        } forEach _eligible;
    };

    sleep _interval;
};

missionNamespace setVariable ["X5AI_HeadlessSchedulerRunning", false];
diag_log "[X5 A3XAI] Headless Client scheduler stopped.";
