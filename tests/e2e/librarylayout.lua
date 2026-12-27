-- The library's layout with real taps: no breadcrumbs at the top, a folder and
-- its breadcrumbs, the filters, the grid / list switch, page turns, picking
-- books, search and authors under the titles.
local H = ...
local S = 0.5
local Settings = require("cyberui/settings")
local sub

local function lib() return H.app().current() end
local function crumb(n)
    local seen = 0
    return H.findWhere(function(e)
        if e.kind == "mono_small" and e.label then seen = seen + 1 end
        return seen == n and e.kind == "mono_small" and e.label ~= nil
    end)
end
local function tap(el) if el then H.tapAt(el.x + el.w / 2, el.y + el.h / 2) end end
local function chip(i)
    local bar = H.findWhere(function(e) return e.chips ~= nil end)
    return bar and bar.chips[i], bar
end

H.step(1, function()
    require("libs/libkoreader-lfs").mkdir(G_reader_settings:readSetting("home_dir") .. "/Layout test")
    Settings.save("library_view", "grid")
    H.app().go("library")
end)
H.step(S, function()
    H.check(crumb(1) == nil, "no breadcrumbs at the top")
    H.shot("y01-root")
    for _i, f in ipairs(require("cyberui/data/library").list(lib():dir()).folders) do
        if f.name == "Layout test" then sub = f end
    end
    H.check(sub ~= nil, "the folder is in the library")
    lib():go(sub.path)
end)
H.step(S, function()
    H.check(crumb(2) ~= nil, "breadcrumbs inside a folder")
    H.shot("y02-folder")
    tap(crumb(1))
end)
H.step(S, function()
    H.check(#lib().trail == 1 and crumb(1) == nil, "a tap on the first breadcrumb goes back to the top")
    tap((chip(3)))
end)
H.step(S, function()
    H.check(lib().filter == "unread" and tostring(#lib().items) == chip(3).sub, "a tap on Unread shows as many books as it says")
    tap((chip(1)))
end)
H.step(S, function()
    H.check(lib().filter == "all", "a tap on All shows everything again")
    local _c, bar = chip(1)
    tap(bar.switch[2])
end)
H.step(S, function()
    H.check(Settings.get("library_view") == "list", "the switch changes to the list")
    H.shot("y03-list")
    local _c, bar = chip(1)
    tap(bar.switch[1])
end)
H.step(S, function()
    H.check(Settings.get("library_view") == "grid", "and back to the grid")
    if lib().pages > 1 then
        H.tap(nil, "forward")
        H.check(lib().page == 2, "the pager turns the page")
        H.tap(nil, "first")
        H.check(lib().page == 1, "and goes back to the first")
    end
    lib():startSelect()
end)
H.step(S, function()
    local tile = H.findWhere(function(e) return e.on_tap ~= nil and e.children and e.children[1] and e.children[1].badge ~= nil end)
    H.check(tile ~= nil, "a book to pick")
    if tile then H.tapAt(tile.x + tile.w / 2, tile.y + tile.h - 12) end   -- (on its text, not its cover)
    H.check(#lib():picked() == 1, "a tap under the cover picks the book")
    H.shot("y04-picking")
    lib():endSelect()
    Settings.save("library_author", true)
    H.app().update()
end)
H.step(S, function()
    H.shot("y05-authors")
    Settings.save("library_author", nil)
    H.app().push("search", { query = "a" })
end)
H.step(S, function()
    H.check(H.screen() == "search" and #lib().items > 0, "search finds books")
    H.shot("y06-search")
    H.app().back()
end)
H.step(S, function()
    H.check(H.screen() == "library", "back in the library")
    require("libs/libkoreader-lfs").rmdir(sub.path)
end)
