#include "..\script_component.hpp"
/*
 * Author: Copilot
 * Exports the currently open terrain to an SVG using ArmaSVGExport.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * Whether the exporter returned an output path <BOOL>
 *
 * Example:
 * [] call afi_svg_autotest_fnc_exportCurrentMap
 *
 * Public: No
 */

private _outputPath = [
    worldName,
    [
        true, // drawLocationNames
        false, // drawGrid
        true, // drawCountlines
        false, // drawTreeObjects
        true, // drawMountainHeightpoints
        false // simpleRoads
    ]
] call SVG_Export_main_fnc_createMapSVG;

if (isNil "_outputPath" || {!(_outputPath isEqualType "" && {_outputPath != ""})}) exitWith {
    diag_log format ["AFI SVG export: exporter returned no path for %1", worldName];
    ["SVG export returned no output path. Check the RPT.", 1, 10] call BIS_fnc_3DENNotification;
    false
};

diag_log format ["AFI SVG export: exporter returned %1 for %2", _outputPath, worldName];
[format ["SVG exporter returned: %1", _outputPath], 0, 12] call BIS_fnc_3DENNotification;
true
