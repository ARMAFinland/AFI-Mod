#include "..\script_component.hpp"
/*
 * Author: Copilot
 * Returns registered world names and optionally copies them to the clipboard in Eden.
 *
 * Arguments:
 * 0: Copy names to the clipboard and show an Eden notification <BOOL> (default: false)
 *
 * Return Value:
 * Sorted world class names <ARRAY of STRINGs>
 *
 * Example:
 * [true] call afi_svg_autotest_fnc_exportWorldNames
 *
 * Public: No
 */

params [["_copy", false, [false]]];

private _worlds = (configProperties [configFile >> "CfgWorldList", "isClass _x", true]) apply {
    configName _x
};
_worlds = _worlds arrayIntersect _worlds;
_worlds sort true;

if (_copy) then {
    if (_worlds isEqualTo []) then {
        ["No worlds found in CfgWorldList.", 1, 10] call BIS_fnc_3DENNotification;
    } else {
        forceUnicode 1;
        copyToClipboard (_worlds joinString (toString [13, 10]));
        [format ["Copied %1 world names to the clipboard.", count _worlds], 0, 10] call BIS_fnc_3DENNotification;
    };
};

_worlds
