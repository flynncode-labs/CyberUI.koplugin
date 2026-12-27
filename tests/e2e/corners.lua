-- One picture of every CyberUI screen, sheet and dialog, for looking over the
-- outlines (docs/OUTLINES.md), and out/geometry.txt with the box of every element
-- on each of them, so two versions can be compared with diff: a change of
-- outline must not move or resize anything. CORNERS_PART=1 or 2 does only half of
-- it, so the halves can run side by side.
local H = ...
local S = 0.25
local App = require("cyberui/app")
local Settings = require("cyberui/settings")
local dir = G_reader_settings:readSetting("home_dir")
local book = dir .. "/kniha08.epub"

local only = tonumber(os.getenv("CORNERS_PART") or "")
local part = 1
local function skipped() return only ~= nil and only ~= part end

local geometry = io.open(H.out .. "/geometry.txt", "w")
-- Every element shown, with its box.
local function boxes(name)
    H.findWhere(function(e)
        geometry:write(string.format("%s %s %d,%d %dx%d\n", name, tostring(e.label or e.text or e.title or e.icon or "-"):gsub("\n", " "),
            e.x, e.y, e.w or 0, e.h or 0))
        return false
    end)
    geometry:flush()
end
local function shot(name)
    if skipped() then return end
    H.step(S, function() boxes(name); H.shot(name) end)
end
-- Show something, then take its picture.
local function show(name, fn)
    if skipped() then return end
    H.step(S, function()
        App.closeDialog()
        local ok, err = pcall(fn)
        H.check(ok, name .. (ok and "" or ": " .. tostring(err)))
    end)
    shot(name)
end
local function screen(name, id, params, set)
    show(name, function()
        App.go("home")
        if id ~= "home" then App.push(id, params) end
        if set then set(App.current()); App.update() end
    end)
end

H.step(1, function()
    Settings.save("cover_style", "image")
    Settings.save("handle", "FLYNN")   -- (else a random one, of any width)
    require("cyberui/data/collections").create("Sci-fi")
    local RC = require("readcollection")
    for i = 0, 5 do RC:addItem(dir .. "/kniha0" .. i .. ".epub", i < 3 and "Sci-fi" or RC.default_collection_name) end
    -- (highlights, as the sidecar of the book would have them)
    local a = { { pageno = 2, page = "x", pos0 = "a", drawer = "lighten", datetime = "2026-12-01 10:00:00", text = "The sky above the port was grey.", note = "Opening" },
        { pageno = 3, page = "y", pos0 = "b", drawer = "lighten", datetime = "2026-12-02 10:00:00", text = "A second highlight." } }
    require("cyberui/data/annotations").kinds = function() return { highlights = a, notes = { a[1] }, bookmarks = {} } end
end)
screen("home", "home")
screen("library", "library")
show("library-list", function() Settings.save("library_view", "list"); App.update() end)
show("library-menu", function() Settings.save("library_view", "grid"); App.go("library"); App.current():menu() end)
show("library-select", function() App.go("library"); App.current():startSelect() end)
screen("folder", "library", { dir = dir })
screen("dossier", "dossier", { path = book })
show("dossier-more", function() H.tap("MORE") end)
screen("metaedit", "metaedit", { path = book })
screen("annotations", "annotations", { path = book, kind = "highlights" })
screen("collections", "collections")
show("confirm", function() App.confirm({ title = "Delete", text = "Sci-fi", danger = true, ok = "Delete" }) end)
screen("history", "history")
for _i, tab in ipairs({ "stats", "streaks", "calendar", "goal" }) do
    screen("history-" .. tab, "history", nil, function(s) s.tab = tab end)
end
for _i, tab in ipairs({ "look", "covers", "fonts", "home", "gigs", "speed", "about" }) do
    screen("settings-" .. tab, "settings", nil, function(s) s.section = tab end)
end

part = 2
screen("diagnostics", "diagnostics")
screen("gigs", "gigs")
screen("shop", "shop")
screen("shards", "shards")
screen("trash", "trash")
screen("topbar", "topbar")
screen("launcher", "launcher")
screen("launchedit", "launchedit", { id = "library" })
screen("iconpick", "iconpick", { on_pick = function() end })
screen("targetpick", "targetpick", { done = function() end })
screen("fonts", "fonts")
screen("colourpick", "colourpick", { title = "Accent", current = "#FF0055", on_pick = function() end })
screen("dialogs", "dialogs")
screen("updates", "updates")
screen("filepick", "filepick", { dir = dir, on_pick = function() end, title = "Pick" })
show("card", function() App.go("home"); require("cyberui/profileflow").card() end)
show("photo-sheet", function() require("cyberui/profileflow").photo() end)
show("toast", function() App.go("home"); App.toast("BLOCK SHIPPED") end)
show("pager-dialog", function()
    local options = {}
    for i = 1, 40 do options[i] = { label = "Choice " .. i, checked = i == 2 } end
    App.choose({ title = "Long list", options = options })
end)
show("search", function() App.go("home"); App.push("search") end)
if skipped() then return end
for _i, layer in ipairs({ { "num", "?123" }, { "acc", "\u{E1}\u{E3}\u{E7}" } }) do
    H.step(S, function() H.tap(layer[2]) end)
    shot("search-" .. layer[1])
end
H.step(S, function() H.tap("abc") end)
H.step(S, function() H.tap(nil, "down") end)
shot("search-collapsed")
H.step(S, function() H.tap("Cancel") end)
-- KOReader's menu in the style, with the Deck
H.step(S, function() App.closeDialog(); App.go("home"); App.koreaderMenu() end)
shot("menu")
for i = 1, 3 do
    H.step(S, function()
        local m = H.findWhere(function(e) return e.height == require("cyberui/theme").px(42) and e.icon and e.grow end)
        if m then H.tapAt(m.x + m.w * (i + 0.5), m.y + m.h / 2) end
    end)
    shot("menu-" .. i)
end
