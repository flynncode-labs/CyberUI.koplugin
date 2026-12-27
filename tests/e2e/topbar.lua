-- The top bar's four layouts: picked with real taps in the editor, kept with
-- the readouts and the tag, with everything switched on and with a long tag.
-- What a desktop does not have (processor, network files) is given fixed
-- values. Night and the colour schemes are in topbarlooks.lua.
local H = ...
local S = 0.25
local DeviceInfo = require("cyberui/data/device")
local Netstate = require("cyberui/data/netstate")
local Settings = require("cyberui/settings")
local StatusBar = require("cyberui/ui/statusbar")
local Sysinfo = require("cyberui/data/sysinfo")
local lfs = require("libs/libkoreader-lfs")

-- The setting as written to the file.
local function saved(key)
    return require("luasettings"):open(require("datastorage"):getSettingsDir() .. "/cyberui.lua"):readSetting(key)
end
local function write(path, text)
    local dir = ""
    for part in path:match("^/(.*)/[^/]*$"):gmatch("[^/]+") do dir = dir .. "/" .. part; lfs.mkdir(dir) end
    local f = assert(io.open(path, "w"))
    f:write(text)
    f:close()
end
-- The bar of the screen shown, and the text it draws.
local function bar() return H.app().current().clock end
local function said()
    local t = { bar().tag_text }
    for _i, p in ipairs(bar().places) do t[#t + 1] = p.text end
    return table.concat(t, " ")
end
-- Nothing overlaps and nothing passes the edge.
local function whole()
    local b, x = bar(), bar().tag_w
    for _i, p in ipairs(b.places) do
        if p.x < x or p.x + p.w > b.w then return false end
        x = p.x + p.w
    end
    return true
end

local clock = "14:32"
H.step(1, function()
    local root = H.out .. "/root"
    Netstate.ROOT = root
    write(root .. "/proc/sys/kernel/hostname", "apollo\n")
    write(root .. "/proc/net/tcp", "  sl  local_address rem_address   st\n   0: 00000000:0016 00000000:0000 0A 00000000:00000000\n")
    write(root .. "/proc/net/wireless", "Inter-| sta-|   Quality\n face | tus | link level noise\n wlan0: 0000   58.  -61.  -256  0 0 0 0 0 0\n")
    write(root .. "/sys/class/net/wg0/uevent", "DEVTYPE=wireguard\nINTERFACE=wg0\n")
    write(root .. "/sys/class/net/wg0/flags", "0x91\n")
    Netstate.ip = function() return "10.0.0.23" end
    DeviceInfo.clock = function() return clock end
    DeviceInfo.wifi = function() return true end
    DeviceInfo.battery = function() return 87 end
    DeviceInfo.charging = function() return false end
    Sysinfo.cpuLoad = function() return 0.12 end
    Sysinfo.memory = function() return 240, 500 end
    H.app().go("home")
end)
H.step(S, function()
    H.shot("t01-home-legacy")
    H.check(StatusBar.mode() == "legacy" and said() == "CYBR//DECK 14:32 BAT 87% CPU 12% MEM 48%", "nothing chosen: the bar as it was: " .. said())
    Settings.save("topbar_tag", "APOLLO")
    Settings.save("topbar", { "clock", "date", "wifi", "battery", "ssh", "cpu", "mem" })
    H.app().push("topbar")
end)
H.step(S, function() H.shot("t02-editor") end)
for _i, l in ipairs({ { "Compact", "compact" }, { "HUD", "hud" }, { "Terminal", "terminal" } }) do
    H.step(S, function()
        H.tap(l[1])
        H.check(saved("topbar_layout") == l[2], l[1] .. ": a tap chooses it and it is saved")
        H.check(#saved("topbar") == 7 and saved("topbar_tag") == "APOLLO", l[1] .. ": the readouts and the tag stay")
    end)
    H.step(S, function()
        H.check(bar().mode == l[2] and #bar().places == 7 and whole(), l[1] .. ": all seven are shown: " .. said())
        H.shot("t03-editor-" .. l[2])
        H.app().go("home")
    end)
    H.step(S, function()
        H.shot("t04-home-" .. l[2])
        clock = "14:3" .. (2 + _i)
        H.check(StatusBar.tick(bar()) and said():find(clock, 1, true) ~= nil, l[1] .. ": the clock ticks")
        H.check(not StatusBar.tick(bar()), l[1] .. ": nothing new, nothing redrawn")
        Settings.save("topbar_layout", l[2])
        H.app().push("topbar")
    end)
end
-- the readouts are moved and added with taps, and the bar follows
H.step(S, function() H.app().current():setPage(2) end)
H.step(S, function()
    H.shot("t05-readouts")
    local before = table.concat(saved("topbar"), " ")
    H.tap(nil, "down")
    H.check(#saved("topbar") == 7 and table.concat(saved("topbar"), " ") ~= before, "the arrow moves a readout: " .. table.concat(saved("topbar"), " "))
end)
H.step(S, function()
    H.app().current():setPage(H.app().current().pages)
end)
H.step(S, function()
    H.tap(nil, "plus")
    H.check(#saved("topbar") == 8, "one more than the old limit can be added")
end)
-- everything on, with a long tag
H.step(S, function()
    local all = {}
    for _i, it in ipairs(StatusBar.ITEMS) do all[#all + 1] = it.id end
    Settings.save("topbar", all)
    Settings.save("topbar_tag", "apollo-paperwhite-of-the-night-city")
    H.app().go("home")
end)
for _i, l in ipairs(StatusBar.LAYOUTS) do
    H.step(S, function()
        Settings.save("topbar_layout", l.id)
        H.app().update()
    end)
    H.step(S, function()
        local last = bar().places[#bar().places]
        H.check(whole() and (l.id == "legacy" or last.more), l.id .. ": everything on fits, the rest is counted: " .. said())
        H.shot("t06-full-" .. l.id)
    end)
end
H.step(S, function() H.app().push("topbar") end)
H.step(S, function() H.app().current():setPage(2) end)
H.step(S, function() H.shot("t07-no-room") end)
H.step(S, function() H.app().current():setPage(3) end)
H.step(S, function()
    H.shot("t07-no-room-2")
    H.check(H.findWhere(function(e) return type(e.text) == "string" and e.text:find("^NO ROOM") ~= nil end) ~= nil, "the editor says which found no room")
end)
