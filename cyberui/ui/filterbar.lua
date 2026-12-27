-- The filter chips with the grid / list switch at the right end of the same
-- row. When they do not fit (a narrow screen, large text, a long language)
-- the chips first give up their spare padding, then wrap onto more rows, so
-- no label or count is cut and nothing leaves the screen.

local Element = require("cyberui/ui/element")
local Layout = require("cyberui/ui/layout")
local Theme = require("cyberui/theme")

local FilterBar = Element:extend({})

-- Break the chips into rows of at most `w` at their tightest: a list of
-- { chips, used } where `used` counts the gaps too.
local function wrap(chips, w, gap)
    local rows = { { chips = {}, used = 0 } }
    for _i, chip in ipairs(chips) do
        local row, need = rows[#rows], math.min(chip:tightWidth(), w)
        if #row.chips > 0 and row.used + gap + need > w then
            row = { chips = {}, used = 0 }
            rows[#rows + 1] = row
        end
        row.used = row.used + need + (#row.chips > 0 and gap or 0)
        row.chips[#row.chips + 1] = chip
    end
    return rows
end

-- Arrange `chips` and `switch` (a list of buttons) in the width given.
function FilterBar:layout(w)
    self.w = w
    local gap = Theme.get().space.s
    for _i, chip in ipairs(self.chips) do chip.width = nil end
    local switch = Layout.Row:new({ gap = gap, children = self.switch })
    local switch_w = switch:naturalWidth() + 2 * gap   -- (a gap on each side of the room before it)
    local rows = wrap(self.chips, w, gap)
    -- the switch ends the last row, or gets one of its own
    if rows[#rows].used + switch_w > w then rows[#rows + 1] = { chips = {}, used = 0 } end
    local out = {}
    for i, row in ipairs(rows) do
        local last = i == #rows
        local spare = w - row.used - (last and switch_w or 0)
        local kids = {}
        for j, chip in ipairs(row.chips) do
            -- room left over goes back into the padding, up to the usual size
            local tight = math.min(chip:tightWidth(), w)
            local width = math.min(math.max(tight, chip:naturalWidth()), tight + math.floor(spare / (#row.chips - j + 1)))
            spare = spare - (width - tight)
            chip.width = width
            kids[j] = chip
        end
        if last then
            kids[#kids + 1] = Layout.Spacer:new({ grow = true })
            for _j, b in ipairs(self.switch) do kids[#kids + 1] = b end
        end
        out[i] = Layout.Row:new({ gap = gap, children = kids })
    end
    local column = Layout.Column:new({ gap = Theme.get().space.xs, children = out })
    column:layout(w)
    self.children = { column }
    self.h = column.h
end

-- Paint the rows.
function FilterBar:paint(bb, x, y)
    self.x, self.y = x, y
    self.children[1]:paint(bb, x, y)
end

return FilterBar
