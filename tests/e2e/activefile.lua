-- The active book on home: nothing moves from book to book, whatever the title,
-- author or cover, the cover is as tall as the card's inside and filled, and the
-- whole screen still fits. Books are picked with real taps where the recent list has them.
local H = ...
local S = 0.4
local Books = require("cyberui/data/books")
local Covers = require("cyberui/data/covers")
local Settings = require("cyberui/settings")
local Text = require("cyberui/gfx/text")
local Theme = require("cyberui/theme")

local dir = G_reader_settings:readSetting("home_dir")
-- { file, title, author, state } (nil: the book's own)
local BOOKS = {
    { "kniha08", "1 Jurský park", "Michael Crichton" },
    { "kniha05", "Dům v blankytně modrém moři", "TJ Klune" },
    { "kniha00", "Příliš žluťoučký kůň úpěl ďábelské ódy a nejneobhospodařovávatelnějšími cestami šel dál a dál", "Autor Sevelmidlouhýmpříjmením-Novákovský a Šťěpánka Ďáblíková-Třeštíková" },
    { "kniha04" },   -- no author, a wide cover
    { "kniha11" },   -- no author and no cover
    { "kniha06" },   -- a narrow cover
}
local info = Books.info
Books.info = function(path)
    local i = info(path)
    for _i, b in ipairs(BOOKS) do
        if b[2] and path == dir .. "/" .. b[1] .. ".epub" then return setmetatable({ title = b[2], author = b[3] }, { __index = i }) end
    end
    return i
end

-- The parts of the screen that must stay where they are.
local function parts()
    local card = H.findWhere(function(e) return e.shape == "brackets" and e.label == "ACTIVE_FILE" end)
    local p = { card = card }
    local function walk(e)
        if e.drawFace then p.cover = e
        elseif e.kind == "display" then p.title = e
        elseif e.kind == "body" and e.text then p.author = e
        elseif e.book then p.progress = e
        elseif e.kind == "mono" and e.grow then p.percent = e
        elseif e.kind == "mono_small" then p.last = e
        elseif e.variant == "primary" then p.resume = e end
        for _i, c in ipairs(e.children or {}) do walk(c) end
    end
    walk(card)
    p.recent = H.find("RECENT_FILES")
    p.menu = H.findWhere(function(e) return e.shape == "rail" and e.side == "r" end)
    p.footer = H.findWhere(function(e) return e.kind == "mono_small" and e.text and e.text:find("^ROOT@") end)
    return p
end
local NAMES = { "card", "cover", "author", "progress", "percent", "last", "resume", "recent", "menu", "footer" }
-- (the percentage is as wide as the page count beside it leaves it)
local function box(e, n)
    if e and n == "percent" then return string.format("%d,%d", e.x, e.y) end
    return e and string.format("%d,%d %dx%d", e.x, e.y, e.w, e.h) or "missing"
end

local first
H.step(1, function()
    Settings.save("cover_style", "image")
    H.app().go("home")
end)
for i, b in ipairs(BOOKS) do
    H.step(S, function()
        H.app().current().picked = dir .. "/" .. b[1] .. ".epub"
        H.app().update()
    end)
    H.step(S, function()
        local p = parts()
        first = first or p
        for _i, n in ipairs(NAMES) do
            H.check(p[n] and box(p[n], n) == box(first[n], n), b[1] .. ": " .. n .. " " .. box(p[n], n))
        end
        local lh = Text.height("display")
        H.check(#p.title.shown <= 2 and p.title.h == 2 * lh, b[1] .. ": the title has two lines of room: " .. table.concat(p.title.shown, " / "))
        for _i, line in ipairs(p.title.shown) do H.check(Text.width("display", line) <= p.title.w, b[1] .. ": a title line fits") end
        H.check(Text.width("body", p.author.shown[1]) <= p.author.w, b[1] .. ": the author fits: " .. p.author.shown[1])
        H.check(p.title.x >= p.cover.x + p.cover.w and p.title.y >= p.card.y and p.title.y + p.title.h <= p.author.y, b[1] .. ": the title keeps off the cover and the author")
        H.check(p.cover.y == p.title.y and p.cover.y + p.cover.h == p.resume.y + p.resume.h, b[1] .. ": the cover runs from the title's top to Resume's bottom")
        local stroke = Theme.get().size.stroke
        local bb = Covers.get(p.cover.path, p.cover.w - 2 * stroke, p.cover.h - 2 * stroke, p.cover.whole)
        H.check((bb ~= nil) == (b[1] ~= "kniha11"), b[1] .. ": has a cover or the card in its place")
        if bb then H.check(bb:getWidth() == p.cover.w - 2 * stroke and bb:getHeight() == p.cover.h - 2 * stroke, b[1] .. ": the cover fills its frame") end
        local W, HH = require("device").screen:getWidth(), require("device").screen:getHeight()
        H.check(p.footer.y + p.footer.h <= HH and p.menu.y + p.menu.h <= p.footer.y and p.menu.x + p.menu.w <= W, b[1] .. ": the menu and the footer are on the screen")
        H.shot(string.format("a%d-%s", i, b[1]))
    end)
end
H.step(S, function()
    H.check(Covers.fit() == "contain", "the cover fit setting is as it was")
    H.app().current().picked = dir .. "/kniha05.epub"
    Settings.save("cover_style", "ascii")
    H.app().update()
end)
H.step(S, function()
    H.shot("b1-ascii")
    Settings.save("cover_style", "image")
    H.app().update()
end)
H.step(S, function()
    local p = parts()
    H.tapAt(p.cover.x + p.cover.w / 2, p.cover.y + p.cover.h - 10)
end)
H.step(S, function()
    H.check(H.screen() == "dossier", "a tap low on the cover opens the book's details")
    H.app().go("home")
end)
H.step(S, function()
    H.app().current().picked = nil
    H.app().update()
end)
H.step(S, function() H.tap("RESUME") end)
H.step(2, function()
    local R = require("apps/reader/readerui")
    H.check(R.instance and R.instance.document and R.instance.document.file:find("kniha08", 1, true) ~= nil, "RESUME opens the book")
end)
