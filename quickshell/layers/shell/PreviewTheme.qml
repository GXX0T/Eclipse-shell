import QtQuick

// Theme preview colors, copied from Colors and updated for the selected wallpaper.
QtObject {
    id: root

    property color primary: Colors.primary
    property color primaryOn: Colors.primaryOn
    property color secondaryContainer: Colors.secondaryContainer
    property color secondaryContainerOn: Colors.secondaryContainerOn
    property color surfaceContainerHigh: Colors.surfaceContainerHigh
    property color surfaceContainerHighest: Colors.surfaceContainerHighest
    property color surfaceOn: Colors.surfaceOn
    property color surfaceVariantOn: Colors.surfaceVariantOn

    // our name -> matugen name
    readonly property var tokens: ({
            primary: "primary",
            primaryOn: "on_primary",
            secondaryContainer: "secondary_container",
            secondaryContainerOn: "on_secondary_container",
            surfaceContainerHigh: "surface_container_high",
            surfaceContainerHighest: "surface_container_highest",
            surfaceOn: "on_surface",
            surfaceVariantOn: "on_surface_variant"
        })

    Behavior on primary {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }
    Behavior on primaryOn {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }
    Behavior on secondaryContainer {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }
    Behavior on secondaryContainerOn {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }
    Behavior on surfaceContainerHigh {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }
    Behavior on surfaceContainerHighest {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }
    Behavior on surfaceOn {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }
    Behavior on surfaceVariantOn {
        ColorAnimation {
            duration: Properties.themeAnimMs
        }
    }

    // Accept the supported matugen JSON formats:
    //   colors.<name>                 = "#hex"
    //   colors.<mode>.<name>          = "#hex"
    //   colors.<name>.<mode>          = "#hex"
    //   colors.<name>.<mode>.color    = "#hex"
    function lookup(colors, name, mode) {
        var v = colors[name];
        if (v === undefined && colors[mode] !== undefined)
            v = colors[mode][name];
        if (v !== null && typeof v === "object")
            v = v[mode] !== undefined ? v[mode] : v["default"];
        if (v !== null && typeof v === "object")
            v = v.color;
        return typeof v === "string" ? v : undefined;
    }

    function apply(colors, mode) {
        for (var key in tokens) {
            var v = lookup(colors, tokens[key], mode);
            if (v !== undefined)
                root[key] = v;
        }
    }
}
