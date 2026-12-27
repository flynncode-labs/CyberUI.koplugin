-- The top bar's layouts in night mode, and what every kind of scheme looks like
-- on a screen without colour: Mono, Graphite, a scheme of colours and the
-- reader's own bright accent, light and dark, on settings, home and the library.
local H = ...
local S = 0.25
local DeviceInfo = require("cyberui/data/device")
local Netstate = require("cyberui/data/netstate")
local Settings = require("cyberui/settings")
local StatusBar = require("cyberui/ui/statusbar")
local Theme = require("cyberui/theme")

H.step(1, function()
    DeviceInfo.clock = function() return "14:32" end
    DeviceInfo.wifi = function() return true end
    DeviceInfo.battery = function() return 87 end
    DeviceInfo.charging = function() return false end
    Netstate.ssh = function() return 22 end
    Netstate.vpn = function() return "up" end
    Settings.save("topbar_tag", "APOLLO")
    Settings.save("topbar", { "clock", "date", "wifi", "battery", "ssh", "vpn", "goal" })
    Settings.save("topbar_layout", "hud")
    Settings.save("custom_accent", "#F2C94C")
    Settings.save("cover_style", "card")
end)
for _i, c in ipairs({ { "mono", "light" }, { "mono", "dark" }, { "graphite", "light" }, { "graphite", "dark" }, { "amber", "light" }, { "amber", "dark" }, { "custom", "light" } }) do
    H.step(S, function()
        Settings.save("scheme", c[1])
        Settings.save("mode", c[2])
        Theme.refresh()
        H.app().go("settings")
        H.app().current().section = "home"
        H.app().update()
    end)
    H.step(S, function() H.shot("l01-settings-" .. c[1] .. "-" .. c[2]); H.app().go("library") end)
    H.step(S, function() H.shot("l02-library-" .. c[1] .. "-" .. c[2]) end)
end
H.step(S, function()
    H.check(Settings.get("custom_accent") == "#F2C94C" and Settings.get("scheme") == "custom", "the reader's own colours are kept as they are")
    Settings.save("scheme", "mono")
    Settings.save("mode", "system")
    require("device").screen:toggleNightMode()
    G_reader_settings:saveSetting("night_mode", true)
    Theme.refresh()
    H.app().go("home")
end)
for _i, l in ipairs(StatusBar.LAYOUTS) do
    H.step(S, function() Settings.save("topbar_layout", l.id); H.app().update() end)
    H.step(S, function()
        H.check(H.app().current().clock.mode == l.id, l.id .. " in night mode")
        H.shot("l03-night-" .. l.id)
    end)
end
H.step(S, function()
    G_reader_settings:saveSetting("night_mode", false)
    require("device").screen:toggleNightMode()
end)
