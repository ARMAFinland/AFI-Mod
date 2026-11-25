#include "..\script_component.hpp"
/*
 * Author: Copilot
 * Copies an autotest manifest for registered worlds to the clipboard in Eden.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * Whether the manifest was copied <BOOL>
 *
 * Example:
 * [] call afi_svg_autotest_fnc_generateAutotest
 *
 * Public: No
 */

private _worlds = [] call FUNC(exportWorldNames);
if (_worlds isEqualTo []) exitWith {
    ["No worlds found in CfgWorldList; autotest data was not copied.", 1, 10] call BIS_fnc_3DENNotification;
    false
};

private _manifest = toJSON ["AFI_SVG_AUTOTEST", 1, _worlds];
forceUnicode 1;
copyToClipboard _manifest;
[format ["Copied autotest data for %1 worlds. Run the SVG autotest helper.", count _worlds], 0, 12] call BIS_fnc_3DENNotification;
true
