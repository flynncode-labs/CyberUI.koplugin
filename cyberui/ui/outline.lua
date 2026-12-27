-- The outlines of the style: what a thing is decides which of its corners are
-- cut and how deep. Widgets name a role and never a corner, so everything that
-- does the same job has the same shape on every screen, in every state. The
-- rules and the exceptions to them are in docs/OUTLINES.md.

local Theme = require("cyberui/theme")

local Outline = {}

-- role -> the corners cut (see Paint) and the theme size that says how deep.
local ROLES = {
    action       = { "rl", "cut" },         -- a button that does something
    back         = { "t", "cut" },          -- the way back, pointing left
    card         = { "r", "cut" },          -- a piece of content: a book, a collection, a note
    tile         = { "r", "cut_small" },    -- a small one, one of several: a number, a choice, a tag
    frame        = { "tb", "cut" },         -- what holds the rest: a dialog, the operator's panels
    frame_small  = { "tb", "cut_small" },   -- the same around something small: the face, a notice
    square       = { "", nil },             -- parts that join up, grids, keys and fields
}

-- How deep the corners of a role are cut (0 for none) and which ones.
function Outline.of(role)
    local r = ROLES[role]
    local th = Theme.get()
    if not r[2] or not th.decor.chamfer then return 0, "" end
    return th.size[r[2]], r[1]
end

return Outline
