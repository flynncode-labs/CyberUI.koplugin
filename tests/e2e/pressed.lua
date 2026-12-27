-- A pressed element is shown inverted; once its action is done, an e-ink panel
-- must show it as it was. The screen in memory is always right, the panel only
-- shows what was refreshed, so this keeps a panel of its own: every refresh
-- copies its area there, and the two are compared after each press and close.
local H = ...
local S = 0.4
local BB = require("ffi/blitbuffer")
local Screen = require("device").screen
local UIManager = require("ui/uimanager")

local panel
for _i, name in ipairs({ "refreshFullImp", "refreshPartialImp", "refreshFlashPartialImp", "refreshUIImp", "refreshFlashUIImp", "refreshFastImp", "refreshA2Imp" }) do
    local real = Screen[name]
    if real then
        Screen[name] = function(self, x, y, w, h, ...)
            if panel then
                x, y = math.max(0, math.floor(x or 0)), math.max(0, math.floor(y or 0))
                w, h = math.min(w or panel:getWidth(), panel:getWidth() - x), math.min(h or panel:getHeight(), panel:getHeight() - y)
                panel:blitFrom(Screen.bb, x, y, x, y, w, h)
            end
            return real(self, x, y, w, h, ...)
        end
    end
end

-- How many of the points of `el` (every third one) the panel shows otherwise than the memory.
local function stale(el)
    local n = 0
    for y = el.y, el.y + el.h - 1, 3 do
        for x = el.x, el.x + el.w - 1, 3 do
            if panel:getPixel(x, y):getColor8().a ~= Screen.bb:getPixel(x, y):getColor8().a then n = n + 1 end
        end
    end
    return n
end
local function all() return { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() } end

H.step(1, function()
    H.app().go("home")
end)
H.step(S, function()
    panel = BB.new(Screen:getWidth(), Screen:getHeight(), Screen.bb:getType())
    panel:blitFrom(Screen.bb, 0, 0, 0, 0, panel:getWidth(), panel:getHeight())
end)
local CASES = {
    { "a tap on the avatar", "tap", function() return H.findWhere(function(e) return e.seed ~= nil end) end },
    { "a hold on the avatar", "hold", function() return H.findWhere(function(e) return e.seed ~= nil end) end },
    { "a hold on the masthead", "hold", function() return H.findWhere(function(e) return e.outline == "frame" and e.on_hold and e.on_tap end) end },
    { "a hold on the progress bar", "hold", function() return H.findWhere(function(e) return e.shape == "none" and e.on_hold end) end },
    { "a hold on a launcher button", "hold", function() return H.find("HISTORY", nil, true) end },
}
for i, c in ipairs(CASES) do
    local el
    H.step(S, function()
        el = c[3]()
        H.check(el ~= nil, "found the element for " .. c[1])
        local x, y = el.x + el.w / 2, el.y + el.h / 2
        if c[2] == "tap" then H.tapAt(x, y) else H.holdAt(x, y); UIManager:forceRePaint() end
    end)
    H.step(S, function()
        H.check(H.app().overlay() ~= nil, c[1] .. " opens a dialog")
        H.check(stale(el) == 0, c[1] .. ": the element is not left inverted under the dialog (" .. stale(el) .. " points)")
        H.shot(string.format("p%d-open", i))
        H.app().back()
        UIManager:forceRePaint()
    end)
    H.step(S, function()
        H.check(H.app().overlay() == nil, c[1] .. ": the dialog closes")
        H.check(stale(all()) == 0, c[1] .. ": the panel shows the screen as it is (" .. stale(all()) .. " points differ)")
        panel:writePNG(string.format("%s/p%d-panel.png", H.out, i))
        panel:blitFrom(Screen.bb, 0, 0, 0, 0, panel:getWidth(), panel:getHeight())
    end)
end
