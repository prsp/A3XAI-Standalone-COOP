/*
  X5 SHK_pos low-level position calculation.
  In: [position,distance,direction]
  Out: position
*/
params [
    ["_pos", [0,0,0], [[]]],
    ["_dst", 0, [0]],
    ["_dir", 0, [0]]
];

private _x = (_pos select 0) + (_dst * sin _dir);
private _y = (_pos select 1) + (_dst * cos _dir);

[_x,_y,0]
