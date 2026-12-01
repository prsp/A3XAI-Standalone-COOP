/*
  X5 Notification

  Global, lightweight mission announcement system.
  Standalone from Exile.

  Params:
    0: STRING - title
    1: STRING - message
    2: NUMBER - duration
*/
params [
    ["_title", "X5 NOTIFICATION", [""]],
    ["_message", "", [""]],
    ["_duration", 6, [0]]
];

if (!hasInterface) exitWith {false};

private _displayText = parseText format [
    "<t align='center' size='1.15' font='PuristaMedium' color='#FFFFFF'>%1</t><br/><t align='center' size='0.95' font='PuristaLight' color='#DDDDDD'>%2</t>",
    _title,
    _message
];

// Use a dedicated title layer and also force a fade-in/fade-out cycle.
// This keeps the notification visible without relying on Exile UI.
titleText [_displayText, "PLAIN DOWN", 0.5];
titleFadeIn 0.2;

private _endTime = time + (_duration max 1);
waitUntil {
    !hasInterface || {time >= _endTime}
};

if (hasInterface) then
{
    titleFadeOut 0.2;
    titleText ["", "PLAIN DOWN", 0.1];
};

true