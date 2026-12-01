/*
  X5 Notification

  Global, lightweight mission announcement system.
  This is intentionally independent from Exile notifications.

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

if !(hasInterface) exitWith {};

private _displayText = parseText format [
    "<t align='center' size='1.15' font='PuristaMedium' color='#FFFFFF'>%1</t><br/><t align='center' size='0.95' font='PuristaLight' color='#DDDDDD'>%2</t>",
    _title,
    _message
];

titleText [_displayText, "PLAIN DOWN", 0.5];
uiSleep _duration;
titleText ["", "PLAIN DOWN", 0.1];
true
