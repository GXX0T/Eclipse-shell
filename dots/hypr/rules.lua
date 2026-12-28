        hl.define_submap("quickshell_capture", function()
        -- Emergency escape hatch back to normal binds
        hl.bind("CTRL + SHIFT + Escape", hl.dsp.submap("reset"))
        end
        )
        hl.window_rule({
            name  = "suppress-maximize-events",
            match = { class = ".*" },
            suppress_event = "maximize",
        })
        hl.window_rule({
            name  = "fix-xwayland-drags",
            match = {
                class      = "^$",
                title      = "^$",
                xwayland   = true,
                float      = true,
                fullscreen = false,
                pin        = false,
            },
            no_focus = true,
        })
        hl.window_rule({
            name  = "move-hyprland-run",
            match = { class = "hyprland-run" },
            move  = "20 monitor_h-120",
            float = true,
        })
        hl.window_rule({
            name = "vesktop-special",
            match = { class = "^(vesktop)$" },
                       workspace = "special:magic silent"
        })
        hl.window_rule({
            name = "spotify-special",
            match = { class = "^(Spotify)$" },
                       workspace = "special:magic silent"
        })
        hl.layer_rule({
            name = "quickshell-bar-blur",
            match = { namespace = "^quickshell:.*$" },
            blur = true,
            blur_popups = true,
            ignore_alpha = 0.01,
        })
        hl.window_rule({
            name = "eclipse_installer_float",
            match = { title = "^Eclipse Shell Installer$" },
            float = true,
            center = true,
            size = { 520, 740 },
        })
        hl.window_rule({
            name = "quickshell-file-picker",
            match = { title = "^(Choose Profile Picture)$" },
                       float = true,
                       center = true,
                       size = "860 560",
        })

        hl.layer_rule({
            name = "quickshell-notifications-blur",
            match = { namespace = "^quickshell:notifications$" },
            blur = true,
            ignore_alpha = 0.25,
        })
        hl.layer_rule({
            name = "quickshell-power-menu-noanim",
            match = { namespace = "^quickshell:power-menu$" },
            no_anim = true,
        })
        hl.layer_rule({
            name = "quickshell-noanim",
            match = { namespace = "^quickshell:.*$" },
            no_anim = true,
        })
        hl.layer_rule({
            name = "quickshell-desktop-widgets-noblur",
            match = { namespace = "^quickshell:desktop-widgets$" },
            blur = false,
        })
