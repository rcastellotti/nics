hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.config({
    general = {
        layout = "dwindle",
        gaps_in = 3,
        gaps_out = 2,
        border_size = 2,
        col = {
            active_border = "rgb(4c7899)",
            inactive_border = "rgb(333333)",
        },
    },
    dwindle = { preserve_split = true },
    animations = { enabled = false },
    cursor = { enable_hyprcursor = true },
    decoration = {
        rounding = 0,
        blur = { enabled = false },
        shadow = { enabled = false },
    },
    input = {
        natural_scroll = true,
        touchpad = { natural_scroll = true, tap_to_click = true },
    },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("uwsm app -- keepassxc")
    hl.exec_cmd('apply-theme; systemctl --user start hyprlauncher.service; exec uwsm app -- waybar')
end)

for _, name in ipairs({ "wifi", "bluetooth" }) do
    hl.window_rule({
        match = { initial_class = "com[.]example[.]scratch-" .. name },
        float = true,
        center = true,
        workspace = "special:" .. name .. " silent",
    })
end

local function run(key, command, options)
    hl.bind(key, hl.dsp.exec_cmd(command), options or {})
end

run("SUPER + SPACE", "hyprlauncher")
run("SUPER + RETURN", "ghostty")
run("SUPER + ALT + T", "toggle-theme")
run("SUPER + ALT + L", "hyprlock")
run("SUPER + ESCAPE", "wlogout")
run("SUPER + S", "ghostty -e caddy file-server --listen localhost:9172 --browse")
run("SUPER + B", "firefox")
run("SUPER + N", "zeditor /home/rc/g/nics")
run("SUPER + Z", "zeditor")
run("SUPER + T", "Telegram")
run("PRINT", "hyprscreenshot --notify")
run("XF86AudioRaiseVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+", { repeating = true })
run("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", { repeating = true })
run("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
run("XF86MonBrightnessUp", "brightnessctl set 5%+", { repeating = true })
run("XF86MonBrightnessDown", "brightnessctl set 5%-", { repeating = true })

hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + V", hl.dsp.window.fullscreen())
hl.bind("SUPER + J", hl.dsp.layout("togglesplit"))
hl.bind("SUPER + SHIFT + SPACE", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + ALT + LEFT", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("SUPER + ALT + RIGHT", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

for key, direction in pairs({
    h = "left", Left = "left",
    Down = "down",
    k = "up", Up = "up",
    l = "right", Right = "right",
}) do
    hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = direction }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
end
hl.bind("SUPER + SHIFT + J", hl.dsp.window.move({ direction = "down" }))

for workspace = 1, 10 do
    local key = workspace % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = workspace }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace }))
end
