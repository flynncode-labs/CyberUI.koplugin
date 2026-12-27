-- The status line across the top of every screen: the tag on the left (the
-- reader's own text), then the readouts the reader chose, in their order, drawn
-- in one of four layouts (System > Home > Top bar; see ui/statusrow.lua). The
-- choice of readouts is the same in all of them. Once a minute only the `live`
-- readouts (clock, date, battery, Wi-Fi, SSH...) are read again, and the bar is
-- redrawn only when that shows; the rest are read when a screen is
-- drawn, so jumpy values like processor load never cause e-ink refreshes by
-- themselves.

local DeviceInfo = require("cyberui/data/device")
local Netstate = require("cyberui/data/netstate")
local Settings = require("cyberui/settings")
local StatusRow = require("cyberui/ui/statusrow")
local Theme = require("cyberui/theme")
local _ = require("cyberui/gettext")

local StatusBar = {}

StatusBar.TAG = "CYBR//DECK"
StatusBar.DEFAULT = { "clock", "battery", "cpu", "mem" }
StatusBar.MAX = 6   -- the most the legacy layout shows; the others show what fits

-- The layouts, in menu order.
StatusBar.LAYOUTS = {
    { id = "legacy", name = _("Legacy") },
    { id = "compact", name = _("Compact") },
    { id = "hud", name = _("HUD") },
    { id = "terminal", name = _("Terminal") },
}

-- Percent text for a fraction, or nil.
local function pct(f)
    return f and string.format("%d%%", math.floor(f * 100 + 0.5)) or nil
end

-- A reading from KOReader's power code, or nil.
local function power(method)
    local ok, v = pcall(function()
        local pd = require("device"):getPowerDevice()
        return pd[method](pd)
    end)
    return ok and v or nil
end

-- What a state that is on, off or not known (nil) says.
local function state(v, on)
    if v == nil then return "?" end
    return v and on or _("OFF")
end

-- Every readout the bar can show: its name in the editor, its short name in
-- the bar (`hud` when the HUD has its own; `bare` ones need none on one line)
-- and `value`, which reads it now: the text, or nil when the device has no such
-- thing (it is left out then), and a level from 0 to 1 for the `gauge` drawn
-- with it. `live` ones are read again every minute, "presence" only to see
-- whether there is still something to show. `legacy` is the text in the old
-- layout where it differs, `muted` ones are quiet there.
StatusBar.ITEMS = {
    { id = "clock", name = _("Clock"), code = "TIME", hud = "LOCAL", bare = true, time = true, live = true,
        value = function() return DeviceInfo.clock() end },
    { id = "date", name = _("Date"), code = "DATE", bare = true, time = true, live = true, value = function() return os.date("%d.%m") end },
    { id = "wifi", name = _("Wi-Fi"), code = "WIFI", hud = "UPLINK", gauge = "bars", muted = true, live = true,
        value = function()
            local on = DeviceInfo.wifi()
            return on and _("ON") or _("OFF"), on and 1 or 0
        end,
        legacy = function(v) return v == _("ON") and _("WIFI") or "" end },
    { id = "battery", name = _("Battery"), code = "BAT", gauge = "battery", live = true,
        value = function()
            local p = DeviceInfo.battery()
            if not p then return nil end
            return p .. "%" .. (DeviceInfo.charging() and "+" or ""), math.max(0, math.min(1, p / 100))
        end,
        legacy = function(v) return v:sub(-1) == "+" and "BAT+ " .. v:sub(1, -2) or "BAT " .. v end },
    { id = "light", name = _("Frontlight"), code = "LUM", value = function()
        local v = require("device"):hasFrontlight() and power("frontlightIntensity")
        return v and tostring(v) or nil
    end },
    { id = "cpu", name = _("Processor load"), code = "CPU", value = function() return pct(require("cyberui/data/sysinfo").cpuLoad()) end },
    { id = "mem", name = _("Memory"), code = "MEM", value = function()
        local used, total = require("cyberui/data/sysinfo").memory()
        return used and pct(used / total)
    end },
    { id = "disk", name = _("Storage"), code = "DSK", value = function()
        local drives = require("cyberui/data/sysinfo").storage()
        local d = drives[1]
        return d and pct(d.used / d.total)
    end },
    { id = "book", name = _("Book progress"), code = "FILE", value = function()
        local History = require("cyberui/data/history")
        local cur = History.current()
        return cur and pct(require("cyberui/data/books").state(cur.path).percent)
    end },
    { id = "uptime", name = _("Uptime"), code = "UP", value = function()
        local up = require("cyberui/data/sysinfo").uptime().total
        return up and string.format("%dH%02d", math.floor(up / 3600), math.floor(up % 3600 / 60))
    end },
    { id = "goal", name = _("Daily goal"), code = "GOAL", value = function()
        local read = require("cyberui/format").minutes(require("cyberui/data/stats").today())
        return string.format("%d/%dM", read, Settings.get("daily_goal", 30))
    end },
    { id = "signal", name = _("Wi-Fi signal"), code = "SIG", gauge = "bars", live = "presence", value = function()
        local p = DeviceInfo.wifi() and Netstate.signal()
        if not p then return nil end
        return p .. "%", p / 100
    end },
    { id = "ip", name = _("IP address"), code = "IP", bare = true, live = true, value = function() return DeviceInfo.wifi() and Netstate.ip() or nil end },
    { id = "ssh", name = _("SSH server"), code = "SSH", live = true, value = function()
        local port = Netstate.ssh()
        return state(port, ":" .. tostring(port))
    end },
    { id = "vpn", name = _("WireGuard"), code = "WG", live = true, value = function() -- i18n: keep
        local v = Netstate.vpn()
        if v == "down" then return _("DOWN") end
        return state(v and v == "up", _("UP"))
    end },
    { id = "warmth", name = _("Frontlight warmth"), code = "TINT", value = function()
        local v = require("device"):hasNaturalLight() and power("frontlightWarmth")
        return v and tostring(v) or nil
    end },
    { id = "host", name = _("Device name"), code = "HOST", bare = true, value = function() return Netstate.hostname() end },
}

local by_id = {}
for _i, it in ipairs(StatusBar.ITEMS) do
    by_id[it.id] = it
    it.legacy = it.legacy or function(v) return it.bare and v or it.code .. " " .. v end
end

-- The item with this id, or nil.
function StatusBar.item(id)
    return by_id[id]
end

-- The ids chosen, in order.
function StatusBar.shown()
    return Settings.get("topbar", StatusBar.DEFAULT)
end

-- The layout in use.
function StatusBar.mode()
    local id = Settings.get("topbar_layout", "legacy")
    for _i, l in ipairs(StatusBar.LAYOUTS) do
        if l.id == id then return id end
    end
    return "legacy"
end

-- The tag text on the left.
function StatusBar.tag()
    local t = Settings.get("topbar_tag")
    return (t and t ~= "") and t or StatusBar.TAG
end

-- The terminal's prompt in two parts, the name (cut when it is too long) and
-- its end: from the reader's own tag, else the device's name. A tag that already
-- ends like a prompt stays as it is.
function StatusBar.prompt()
    local t = Settings.get("topbar_tag")
    if not t or t == "" then t = Netstate.hostname() or DeviceInfo.name() end
    local name, last = t:match("^(.-)([#$>%%])$")
    if name then return name, last end
    return t:lower(), ":~#"
end

local sample   -- id -> { text, level } while StatusBar.sampled runs

-- What an item reads now: its text ("" for nothing) and level.
function StatusBar.reading(it)
    local kept = sample and sample[it.id]
    if kept then return kept[1], kept[2] end
    local text, level = it.value()
    text = text or ""
    if sample then sample[it.id] = { text, level } end
    return text, level
end

-- Run fn() with every item read once at most, so several bars and a list agree
-- (and the processor's load, measured since the last look, is not looked at twice).
function StatusBar.sampled(fn)
    sample = {}
    local ok, result = pcall(fn)
    sample = nil
    if not ok then error(result, 0) end
    return result
end

-- Fill the cells with what each item reads now (only the live ones when
-- `live_only`). True when anything changed.
local function fill(cells, live_only)
    local changed = false
    for _i, c in ipairs(cells) do
        if c.item.live or not live_only then
            local text, level = StatusBar.reading(c.item)
            local same = text == c.text or (live_only and c.item.live == "presence" and (text == "") == (c.text == ""))
            if not same then c.text, c.level, changed = text, level, true end
        end
    end
    return changed
end

-- Build the bar, in the layout in use or the one given. Returns it twice: the
-- second is what the app ticks.
function StatusBar.build(mode)
    mode = mode or StatusBar.mode()
    local cells = {}
    for _i, id in ipairs(StatusBar.shown()) do
        if by_id[id] then cells[#cells + 1] = { item = by_id[id], text = "" } end
    end
    fill(cells)
    local tag, tag_end = StatusBar.tag(), nil
    if mode == "terminal" then tag, tag_end = StatusBar.prompt() end
    local row = StatusRow:new({ mode = mode, cells = cells, tag = tag, tag_end = tag_end,
        max = mode == "legacy" and StatusBar.MAX or nil })
    return row, row
end

-- How much taller the bar is than the one line the pages were measured for.
function StatusBar.extraHeight()
    return math.max(0, StatusRow:new({ mode = StatusBar.mode() }):naturalHeight() - Theme.get().size.status)
end

-- Read the live items again; when one changed, lay the bar out anew. True, so
-- the caller repaints it, only when that shows: a readout there is no room for
-- may change without an e-ink refresh.
function StatusBar.tick(row)
    if not fill(row.cells, true) then return false end
    local before = row:look()
    row:layout(row.w, row.h)
    return row:look() ~= before
end

return StatusBar
