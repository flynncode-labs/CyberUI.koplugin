-- The top bar as one element, in the layout given: "legacy" (tag, ruler,
-- readouts), "compact" (one line with a black tag chip and small gauges), "hud"
-- (joined cells, each a dark label over its value) or "terminal" (an inverted
-- strip with a prompt). The bar measures what it is given: when the readouts do
-- not all fit, the last ones are left out and a "+2" says how many, so nothing
-- is ever cut by the edge. `hidden` then holds their ids.

local Element = require("cyberui/ui/element")
local Outline = require("cyberui/ui/outline")
local Paint = require("cyberui/gfx/paint")
local Text = require("cyberui/gfx/text")
local Theme = require("cyberui/theme")

local floor = math.floor

local KIND = "mono_small"

-- cells: { { item, text, level }, ... } in the reader's order, the text "" when
-- there is nothing to show now. tag_end is kept whole after a tag cut short.
local StatusRow = Element:extend({ mode = "legacy", tag = "" })

-- The top of a line of text centred in a box.
local function middle(y, h, kind)
    return y + floor((h - Text.height(kind)) / 2)
end

-- A small battery filled to `level`.
local function battery(bb, x, y, w, h, level, c)
    local nub, t = Theme.px(2), Theme.px(1)
    Paint.frame(bb, x, y, w - nub, h, t, c)
    Paint.fill(bb, x + w - nub, y + floor(h / 4), nub, h - 2 * floor(h / 4), c)
    local inset = 2 * t
    Paint.fill(bb, x + inset, y + inset, floor((w - nub - 2 * inset) * level + 0.5), h - 2 * inset, c)
end

-- Four rising signal bars: solid up to `level`, outlines after it.
local function bars(bb, x, y, w, h, level, c)
    local gap, t = Theme.px(1), Theme.px(1)
    local bw = floor((w - 3 * gap) / 4)
    local lit = level > 0 and math.max(1, floor(level * 4 + 0.5)) or 0
    for i = 1, 4 do
        local bh = floor(h * i / 4 + 0.5)
        local bx = x + (i - 1) * (bw + gap)
        if i <= lit then Paint.fill(bb, bx, y + h - bh, bw, bh, c)
        else Paint.frame(bb, bx, y + h - bh, bw, bh, t, c) end
    end
end

local GAUGES = { battery = { battery, 19, 10 }, bars = { bars, 17, 11 } }

---------------------------------------------------------------- layouts
-- Each has: height(), gap (between readouts), tag_share (the most of the width
-- the tag may take), tag_pad (the padding in it), tag_min, text(cell),
-- cellWidth(cell, text), moreWidth(text), spread(row, spare) to use up the width
-- left over and draw(row, bb, x, y, th). `pad` is room kept at both ends, `lead`
-- after the tag.

local LAYOUTS = {}

LAYOUTS.legacy = {
    tag_share = 0.4,
    height = function() return Theme.get().size.status end,
    gap = function() return Theme.get().space.m end,
    lead = function() return Theme.get().space.m end,
    text = function(cell) return cell.item.legacy(cell.text) end,
    -- the ruler takes what is left
    spread = function(row, spare)
        for _i, p in ipairs(row.places) do p.x = p.x + spare end
    end,
    draw = function(row, bb, x, y, th)
        local ty = middle(y, row.h, KIND)
        Text.draw(bb, x, ty, KIND, row.tag_text, th.c.ink)
        local from = x + row.tag_w + th.space.m
        local to = x + (row.places[1] and row.places[1].x or row.w + th.space.m) - th.space.m
        if th.decor.ruler ~= false and to > from then
            local h = Theme.px(7)
            Paint.ticks(bb, from, y + floor((row.h - h) / 2), to - from, h, Theme.px(14), th.size.hair, th.c.muted)
        end
        for _i, p in ipairs(row.places) do
            Text.draw(bb, x + p.x, ty, KIND, p.text, (p.more or p.item.muted) and th.c.muted or th.c.ink)
        end
    end,
}

-- What a readout says after its short name, unless it speaks for itself.
local function named(cell)
    return cell.item.bare and cell.text or cell.item.code .. " " .. cell.text
end

LAYOUTS.compact = {
    height = function() return Theme.get().size.status end,
    gap = function() return Theme.get().space.l end,
    tag_pad = function() return 2 * Theme.get().space.s end,
    text = function(cell) return cell.level and cell.item.gauge and cell.text or named(cell) end,
    cellWidth = function(cell, text)
        local gauge = cell.level and GAUGES[cell.item.gauge]
        return Text.width(KIND, text) + (gauge and Theme.px(gauge[2]) + Theme.get().space.xs or 0)
    end,
    -- the clock and date the reader put first stay by the chip; the rest is on the right
    spread = function(row, spare)
        local n = 0
        while row.places[n + 1] and row.places[n + 1].item and row.places[n + 1].item.time do n = n + 1 end
        for i = n + 1, #row.places do row.places[i].x = row.places[i].x + spare end
    end,
    draw = function(row, bb, x, y, th)
        local ty = middle(y, row.h, KIND)
        local cut, corners = Outline.of("tile")
        Paint.chamfer(bb, x, y, row.tag_w, row.h, cut, corners, th.c.ink)
        Text.draw(bb, x + th.space.s, ty, KIND, row.tag_text, th.c.on_ink)
        for _i, p in ipairs(row.places) do
            local px_ = x + p.x
            local gauge = p.level and GAUGES[p.item.gauge]
            if gauge then
                local gw, gh = Theme.px(gauge[2]), Theme.px(gauge[3])
                gauge[1](bb, px_, y + floor((row.h - gh) / 2), gw, gh, p.level, th.c.ink)
                px_ = px_ + gw + th.space.xs
            end
            Text.draw(bb, px_, ty, KIND, p.text, th.c.ink)
        end
    end,
}

LAYOUTS.hud = {
    height = function() return Text.height("micro") + Text.height(KIND) + 3 * Theme.px(2) end,
    gap = function() return 0 end,
    tag_pad = function() return 2 * Theme.get().space.m end,
    tag_min = function() return Text.width("micro", "NODE") end,
    text = function(cell) return cell.text end,
    cellWidth = function(cell, text)
        return math.max(Text.width(KIND, text), Text.width("micro", cell.item.hud or cell.item.code)) + 2 * Theme.get().space.s
    end,
    moreWidth = function(text) return Text.width(KIND, text) + 2 * Theme.get().space.s end,
    -- every cell a little wider, the tag's takes the rest, so the strip spans the bar
    spread = function(row, spare)
        local each = math.min(Theme.px(12), floor(spare / (#row.places + 1)))
        local grown = spare - each * #row.places
        row.tag_w = row.tag_w + grown
        for i, p in ipairs(row.places) do
            p.x, p.w = p.x + grown + (i - 1) * each, p.w + each
        end
    end,
    draw = function(row, bb, x, y, th)
        local cut, corners = Outline.of("frame_small")
        local line = th.size.stroke
        local head = Text.height("micro") + Theme.px(2)
        Paint.chamfer(bb, x, y, row.w, head, cut, "t", th.c.ink)   -- (the head has only the top corner)
        Paint.chamferFrame(bb, x, y, row.w, row.h, cut, corners, line, th.c.ink)
        local function cell(cx, cw, label, text, left)
            local function at(kind, s) return left and cx + th.space.m or cx + floor((cw - Text.width(kind, s)) / 2) end
            Text.draw(bb, at("micro", label), y + Theme.px(1), "micro", label, th.c.on_ink)
            Text.draw(bb, at(KIND, text), middle(y + head, row.h - head - line, KIND), KIND, text, th.c.ink)
        end
        cell(x, row.tag_w, "NODE", row.tag_text, true)
        for _i, p in ipairs(row.places) do
            -- one line parts two cells: light in the dark strip, dark under it
            Paint.fill(bb, x + p.x, y + line, th.size.hair, head - line, th.c.on_ink)
            Paint.fill(bb, x + p.x, y + head, th.size.hair, row.h - head, th.c.ink)
            cell(x + p.x, p.w, p.more and "" or p.item.hud or p.item.code, p.text)
        end
    end,
}

local PIPE = " | "

LAYOUTS.terminal = {
    height = function() return Theme.get().size.status end,
    gap = function() return Text.width(KIND, PIPE) end,
    pad = function() return Theme.get().space.s end,
    text = function(cell) return named(cell):lower() end,
    -- the prompt is followed by a space, not a pipe
    lead = function() return Text.width(KIND, " ") - Text.width(KIND, PIPE) end,
    draw = function(row, bb, x, y, th)
        local ty = middle(y, row.h, KIND)
        Paint.fill(bb, x, y, row.w, row.h, th.c.ink)
        Text.draw(bb, x + th.space.s, ty, KIND, row.tag_text, th.c.on_ink)
        local pipe, last = Text.width(KIND, PIPE), th.space.s + row.tag_w
        for i, p in ipairs(row.places) do
            if i > 1 then Text.draw(bb, x + p.x - pipe, ty, KIND, PIPE, th.c.line) end
            Text.draw(bb, x + p.x, ty, KIND, p.text, th.c.on_ink)
            last = p.x + p.w
        end
        -- the cursor, where there is room for one
        local cw, ch = Theme.px(6), Theme.px(12)
        if last + 2 * cw + th.space.s <= row.w then
            Paint.fill(bb, x + last + cw, y + floor((row.h - ch) / 2), cw, ch, th.c.on_ink)
        end
    end,
}

---------------------------------------------------------------- the element

-- As tall as its layout.
function StatusRow:naturalHeight()
    return LAYOUTS[self.mode].height()
end

-- Place the tag and as many readouts as the width holds, in order.
function StatusRow:layout(w, h)
    Element.layout(self, w, h)
    local look = LAYOUTS[self.mode]
    local pad = look.pad and look.pad() or 0
    local gap, lead = look.gap(), look.lead and look.lead() or 0
    local room = self.w - 2 * pad
    local widest = Theme.px(130)   -- one readout never takes more (a long name)
    local max_tag = floor(room * (look.tag_share or 0.3))
    local tag_pad = look.tag_pad and look.tag_pad() or 0
    local tag_end = self.tag_end or ""
    self.tag_text = Text.fit(KIND, self.tag, max_tag - tag_pad - Text.width(KIND, tag_end)) .. tag_end
    self.tag_w = math.max(Text.width(KIND, self.tag_text), look.tag_min and look.tag_min() or 0) + tag_pad
    local ready = {}
    for i, cell in ipairs(self.cells) do
        if cell.text ~= "" and (not self.max or i <= self.max) then
            local text = Text.fit(KIND, look.text(cell), widest)
            if text ~= "" then
                ready[#ready + 1] = { item = cell.item, level = cell.level, text = text,
                    w = look.cellWidth and look.cellWidth(cell, text) or Text.width(KIND, text) }
            end
        end
    end
    local moreWidth = look.moreWidth or function(text) return Text.width(KIND, text) end
    local base = self.tag_w + lead
    local n, used = #ready, 0
    while true do
        used = base
        for i = 1, n do used = used + gap + ready[i].w end
        if n < #ready then used = used + gap + moreWidth("+" .. #ready - n) end
        if used <= room or n == 0 then break end
        n = n - 1
    end
    self.places, self.hidden = {}, {}
    local x = pad + base
    for i, cell in ipairs(ready) do
        if i <= n then
            x = x + gap
            cell.x = x
            x = x + cell.w
            self.places[i] = cell
        else
            self.hidden[cell.item.id] = true
        end
    end
    for i, cell in ipairs(self.cells) do
        if self.max and i > self.max then self.hidden[cell.item.id] = true end
    end
    if n < #ready then
        local text = "+" .. #ready - n
        self.places[n + 1] = { more = true, text = text, x = x + gap, w = moreWidth(text) }
    end
    if look.spread then look.spread(self, math.max(0, room - used)) end
end

-- Everything laid out that the drawing depends on, as one text to compare.
function StatusRow:look()
    local t = { self.tag_text, self.tag_w }
    for _i, p in ipairs(self.places) do
        t[#t + 1] = table.concat({ p.more and "+" or p.item.id, p.text, tostring(p.level), p.x, p.w }, "\t")
    end
    return table.concat(t, "\n")
end

-- Draw it in its layout.
function StatusRow:draw(bb, x, y)
    LAYOUTS[self.mode].draw(self, bb, x, y, Theme.get())
end

return StatusRow
