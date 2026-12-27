-- Editing the top bar: its layout, picked from real bars drawn with what they
-- would show now, the tag text on the left, then the readouts shown (move up,
-- move down, remove) and the ones that can be added. The bar at the top of
-- this very screen shows each change at once. A readout that is on but found
-- no room says so in its row.

local App = require("cyberui/app")
local Button = require("cyberui/ui/button")
local EditRow = require("cyberui/ui/editrow")
local Frame = require("cyberui/screens/frame")
local Label = require("cyberui/ui/label")
local Layout = require("cyberui/ui/layout")
local Screen = require("cyberui/screens/screen")
local Settings = require("cyberui/settings")
local StatusBar = require("cyberui/ui/statusbar")
local Theme = require("cyberui/theme")
local util = require("util")
local _ = require("cyberui/gettext")

local TopBar = Screen:extend()

-- Save a setting of the bar and redraw.
local function save(key, value)
    Settings.save(key, value)
    App.update()
end

-- A copy of the shown ids.
local function shownCopy()
    local ids = {}
    for i, id in ipairs(StatusBar.shown()) do ids[i] = id end
    return ids
end

-- One readout: its name, what it reads now, then the buttons given.
local function itemRow(it, buttons, hidden)
    local text = StatusBar.reading(it)
    if text == "" then text = _("NO SIGNAL") end
    return EditRow.line({
        Label:new({ text = it.name, kind = "heading", grow = true, color = hidden and "muted" or nil }),
        Label:new({ text = hidden and string.format(_("NO ROOM // %s"), text) or text, kind = "mono_small", color = "muted" }),
    }, buttons)
end

local iconButton = EditRow.button

-- The layouts, each a button with its name over the bar as it would look.
local function layouts(into)
    local th = Theme.get()
    local mode = StatusBar.mode()
    into[#into + 1] = Label:new({ text = _("LAYOUT"), kind = "label" })
    for _i, l in ipairs(StatusBar.LAYOUTS) do
        local function choose() save("topbar_layout", l.id) end
        into[#into + 1] = Layout.Column:new({ gap = th.space.s, pad = { 0, 0, th.space.s, 0 }, on_tap = choose, children = {
            Layout.Row:new({ children = {
                Button:new({ label = l.name, icon = l.id == mode and "check" or nil, icon_size = 16, height = Theme.px(30),
                    variant = l.id == mode and "chip_on" or "chip", on_tap = choose }),
                Layout.Spacer:new({ grow = true }),
            } }),
            (StatusBar.build(l.id)),
        } })
    end
end

-- The tag, and the button to change it.
local function tagRow()
    return Layout.Row:new({ gap = Theme.get().space.m, children = {
        Layout.Column:new({ grow = true, children = {
            Label:new({ text = _("Tag"), kind = "heading" }),
            Label:new({ text = StatusBar.tag(), kind = "mono", color = "muted" }),
        } }),
        Button:new({ label = _("Edit"), on_tap = function()
            App.input(_("Top bar tag"), StatusBar.tag(), function(text)
                save("topbar_tag", util.trim(text or ""))
            end, _("Save"), { placeholder = StatusBar.TAG })
        end }),
    } })
end

-- Build the editor.
function TopBar:build()
    return StatusBar.sampled(function()
        local ids = StatusBar.shown()
        local legacy = StatusBar.mode() == "legacy"
        -- what finds no room in the bar at the top of this screen
        local bar = StatusBar.build()
        bar:layout(require("device").screen:getWidth() - 2 * Theme.get().space.xl)
        local hidden, left_out = bar.hidden, 0
        for _id in pairs(hidden) do left_out = left_out + 1 end

        local body, on = {}, {}
        layouts(body)
        body[#body + 1] = tagRow()
        body[#body + 1] = Label:new({ text = legacy and string.format(_("SHOWN %d/%d"), #ids - left_out, StatusBar.MAX)
            or string.format(_("SHOWN %d/%d"), #ids - left_out, #ids), kind = "label" })
        if left_out > 0 then
            body[#body + 1] = Label:new({ text = _("The bar is full: the last readouts wait until there is room. Move up the ones you need."),
                kind = "small", color = "muted", lines = 2 })
        end
        for i, id in ipairs(ids) do
            local it = StatusBar.item(id)
            if it then
                on[id] = true
                body[#body + 1] = itemRow(it, {
                    iconButton("up", function() local t = shownCopy(); t[i], t[i - 1] = t[i - 1], t[i]; save("topbar", t) end, i > 1),
                    iconButton("down", function() local t = shownCopy(); t[i], t[i + 1] = t[i + 1], t[i]; save("topbar", t) end, i < #ids),
                    iconButton("close", function() local t = shownCopy(); table.remove(t, i); save("topbar", t) end),
                }, hidden[id])
            end
        end
        if #ids < #StatusBar.ITEMS then body[#body + 1] = Label:new({ text = _("AVAILABLE"), kind = "label" }) end
        for _i, it in ipairs(StatusBar.ITEMS) do
            if not on[it.id] then
                body[#body + 1] = itemRow(it, { iconButton("plus", function()
                    if legacy and #ids >= StatusBar.MAX then return App.toast(_("The top bar is full")) end
                    local t = shownCopy()
                    t[#t + 1] = it.id
                    save("topbar", t)
                end) })
            end
        end
        return Frame.page({ screen = self, title = _("Top bar"), path = _("ADD // MOVE // REMOVE"), tab = "settings",
            body = Frame.paged(self, body, _("PAGE")) })
    end)
end

return TopBar
