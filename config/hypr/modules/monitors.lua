-- Displays

hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.25 })

-- for presentation purposes
hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto", scale = 1, mirror = "eDP-1" })

-- Any other display
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
