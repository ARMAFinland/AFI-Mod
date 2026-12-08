#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = COMPONENT_NAME;
        units[] = {};
        weapons[] = {};
        requiredVersion = REQUIRED_VERSION;
        requiredAddons[] = {QGVARMAIN(main), "afi_editor_enhancements", "SVG_Export_main"};
        author[] = {"Tuntematon"};
        authorUrl = GITHUBLINK;
        VERSION_CONFIG;
		skipWhenMissingDependencies = 1;
    };
};

#include "CfgEventHandlers.hpp"

class ctrlMenuStrip;
class Display3DEN {
    class Controls {
        class MenuStrip: ctrlMenuStrip {
            class Items {
                class EGVAR(editor_enhancements,commonToolFolder) {
                    items[] += {QGVAR(exportCurrentMap), QGVAR(exportWorldNames), QGVAR(generateAutotest)};
                };
                class GVAR(exportCurrentMap) {
                    text = "Export current map SVG";
                    action = QUOTE(call FUNC(exportCurrentMap));
                };
                class GVAR(exportWorldNames) {
                    text = "Export world names";
                    action = QUOTE([true] call FUNC(exportWorldNames));
                };
                class GVAR(generateAutotest) {
                    text = "Generate SVG autotest";
                    action = QUOTE(call FUNC(generateAutotest));
                };
            };
        };
    };
};
