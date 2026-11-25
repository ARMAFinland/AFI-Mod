[
    {
        !isNil "SVG_Export_main_fnc_createMapSVG" || {diag_tickTime >= (_this select 0)}
    },
    {
        if (isNil "SVG_Export_main_fnc_createMapSVG") exitWith {
            diag_log format ["AFI SVG autotest: exporter unavailable on %1", worldName];
            endMission "LOSER";
        };

        diag_log format ["AFI SVG autotest: exporting %1", worldName];
        private _outputPath = [
            worldname,
            [
                true, // - [0] : drawLocationNames
                false, // - [1] : drawGrid
                true, // - [2] : drawCountlines
                false, // - [3] : drawTreeObjects
                true, // - [4] : drawMountainHeightpoints
                false // - [5] : simpleRoads
            ]
        ] call SVG_Export_main_fnc_createMapSVG;

        if (isNil "_outputPath" || {!(_outputPath isEqualType "" && {_outputPath != ""})}) exitWith {
            diag_log format ["AFI SVG autotest: exporter returned no path for %1", worldName];
            endMission "LOSER";
        };

        diag_log format ["AFI SVG autotest: exporter returned %1 for %2", _outputPath, worldName];
        endMission "END1";
    },
    [diag_tickTime + 60]
] call CBA_fnc_waitUntilAndExecute;
