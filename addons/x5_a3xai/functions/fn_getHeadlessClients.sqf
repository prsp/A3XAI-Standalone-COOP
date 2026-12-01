/*
  Returns configured, connected Headless Client slot objects.
  Server only.

  HC slots are configured by variable name in settings.hpp, for example HC1/HC2.
  This avoids guessing HC identity from a remote machine; the Arma 3 HC
  workflow explicitly supports named HC slots.
*/
if (!isServer) exitWith {[]};

private _names = getArray (configFile >> "X5_A3XAI_Settings" >> "headlessClientNames");
private _result = [];

{
    private _hc = missionNamespace getVariable [_x, objNull];

    if (
        !isNull _hc &&
        {isPlayer _hc} &&
        {owner _hc > 2}
    ) then
    {
        _result pushBack _hc;
    };
} forEach _names;

_result
