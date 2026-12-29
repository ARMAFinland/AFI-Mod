# SVG Autotest Quick Guide

## Requirements

- AFI Mod, CBA, CBC, ACE3, and [ArmaSVGExport](https://steamcommunity.com/sharedfiles/filedetails/?id=3668042555).
- The terrain mods you want to export.
- BattlEye disabled for the ArmaSVGExport extension.

## Export

To export just the terrain open in Eden, select **Tools > AFI Common Tools > Export current map SVG**. The exporter returns its output path in a notification and the RPT; existing SVGs may be replaced. This action uses its own flags in the addon's `functions\fnc_exportCurrentMap.sqf`, separate from the batch settings below.

For batch export:

1. Launch Arma with the required mods and open any terrain in Eden.
2. Select **Tools > AFI Common Tools > Generate SVG autotest**. The world list is copied to your clipboard.
3. Run `generate.bat` in this folder. It creates the test missions and copies the `-autotest` launch parameter to your clipboard.
4. Close Arma, paste the parameter into the Launcher's startup parameters, and launch with the same mods.
5. After the run, remove the `-autotest` parameter from the Launcher.

VR is skipped. SVGs are written to ArmaSVGExport's `Maps` folder and existing SVGs may be replaced. If a mission fails, search the Arma RPT for `AFI SVG autotest` or `<AutoTest`. The tool does not verify the SVG files.

## Settings and generated files

Tree objects are omitted by default. Edit [init.sqf](init.sqf) to change the export flags; set `drawTreeObjects` to `true` to include trees. Run `generate.bat` again to apply changes to all test missions.

The generator clears its `generated` folder on each run; do not store other files there. If the script path contains spaces or non-ASCII characters, the generator uses `C:\Users\Public\AFI_SVG_Autotest` instead, or the equivalent public user folder. It clears an existing fallback folder only if it was created by this tool.
