    hl.config({
        general = {
            gaps_in  = 4,
            gaps_out = 8,

            border_size = 0,

            col = {
                active_border   = { colors = {"rgba(33ccffee)", "rgba(00ff99ee)"}, angle = 45 },
              inactive_border = "rgba(595959aa)",
            },

            resize_on_border = false,
            allow_tearing = false,
            layout = "dwindle",
        },

        decoration = {
            rounding       = 30,
            rounding_power = 2,

            active_opacity   = 1.0,
            inactive_opacity = 0.90,

            shadow = {
                enabled      = false,
                range        = 4,
                render_power = 3,
                color        = 0xee1a1a1a,
            },

            blur = {
                enabled   = true,
                size      = 2,
                passes    = 4,
                vibrancy  = 0.1696,
            },
        },

        animations = {
            enabled = true,
        },
    })
    hl.config({
        dwindle = {
            preserve_split = true,
        },
    })
    hl.config({
        master = {
            new_status = "master",
        },
    })
    hl.config({
        scrolling = {
            fullscreen_on_one_column = true,
        },
    })
    hl.config({
        misc = {
            force_default_wallpaper = -1,
                disable_hyprland_logo   = false,
        },
    })
    hl.config({ ["misc.middle_click_paste"] = false })
    hl.config({
        layers = {
            allow_new_top_layers_over_existing_fullscreen = true,
        },
    })
