-- A book in a grid: its cover with a status badge, the title under it (and
-- the author, when asked) and a thin progress line. Tap and hold actions come
-- from the caller. Every tile of a grid keeps the same room for its text, so
-- covers and progress lines stay in step whatever the titles are.

local Books = require("cyberui/data/books")
local Cover = require("cyberui/ui/cover")
local Label = require("cyberui/ui/label")
local Layout = require("cyberui/ui/layout")
local Progress = require("cyberui/ui/progress")
local Text = require("cyberui/gfx/text")
local Theme = require("cyberui/theme")

local BookTile = {}

local TITLE, AUTHOR = "small", "mono_small"   -- text kinds (the author's as in a list row)

-- Height of the text under a cover; o: { lines, author } (lines of title, 1
-- by default, and whether a line is kept for the author).
local function textHeight(o)
    return (o.lines or 1) * Text.height(TITLE) + (o.author and Text.height(AUTHOR) or 0)
end

-- How much taller than a one line tile a tile with `o` wants to be, and how
-- much of that its cover can give up instead (one line of title).
function BookTile.extra(o)
    return textHeight(o) - Text.height(TITLE), ((o.lines or 1) > 1) and Text.height(TITLE) or 0
end

-- The text under a cover, from the top of its room: the title, then the
-- author right under it when there is one.
local function caption(title, author, o)
    local kids = { Label:new({ text = title, kind = TITLE, lines = o.lines or 1 }) }
    if o.author and author and author ~= "" then
        kids[2] = Label:new({ text = author, kind = AUTHOR, color = "muted" })
    end
    return Layout.Column:new({ height = textHeight(o), children = kids })
end

-- Height left for the cover in a tile h tall.
local function coverHeight(h, o)
    return h - textHeight(o) - Theme.px(4) - 2 * Theme.get().space.xs
end

-- Build a tile w x h for `path`; o: { on_tap, on_hold, badge, badge_on, lines,
-- author } (a badge given replaces the status one, to mark a selection).
function BookTile.build(path, _w, h, o)
    local th = Theme.get()
    local badge, badge_on = Books.badge(path)
    if o.badge then badge, badge_on = o.badge, o.badge_on end
    local info = Books.info(path)
    return Layout.Column:new({ gap = th.space.xs, on_tap = o.on_tap, on_hold = o.on_hold, children = {
        Cover:new({ path = path, height = coverHeight(h, o), badge = badge, badge_on = badge_on }),
        caption(info.title, info.author, o),
        Progress:new({ value = Books.state(path).percent, segments = 1, height = Theme.px(4) }),
    } })
end

-- Build a folder tile w x h: the cover of `first` (its first book, or nil
-- when it has none) stacked as a folder, `count` books inside; o: { on_tap,
-- on_hold, lines, author } as for a book, so both line up in one grid.
function BookTile.folder(folder, _w, h, count, first, o)
    local th = Theme.get()
    return Layout.Column:new({ gap = th.space.xs, on_tap = o.on_tap, on_hold = o.on_hold, children = {
        Cover:new({ path = first, title = not first and folder.name or nil, height = coverHeight(h, o),
            folder = true, stack = first ~= nil, count = count }),
        caption(folder.name, nil, o),
        Layout.Spacer:new({ height = Theme.px(4) }),
    } })
end

return BookTile
