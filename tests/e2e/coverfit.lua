-- The ways a cover fits its frame, chosen with real taps: whole, filled and
-- cropped, stretched; in the library, on a book's page, as ASCII art and at
-- night, and written to the settings file.
local H = ...
local S = 0.5
local Covers = require("cyberui/data/covers")
local Settings = require("cyberui/settings")

local function covers()
    H.app().go("settings")
    H.app().current().section = "covers"
    H.app().update()
end
-- The covers with a picture on screen: how many, and how many fill their frame.
local function filled()
    local n, full = 0, 0
    local stroke = require("cyberui/theme").get().size.stroke
    H.findWhere(function(e)
        if e.drawFace and e.path and not e.stack then
            local w, h = e.w - 2 * stroke, e.h - 2 * stroke
            local bb = Covers.get(e.path, w, h, e.whole)
            if bb then
                n = n + 1
                if bb:getWidth() == math.floor(w) and bb:getHeight() == math.floor(h) then full = full + 1 end
            end
        end
        return false
    end)
    return n, full
end
-- The setting as written to the file.
local function saved()
    return require("luasettings"):open(require("datastorage"):getSettingsDir() .. "/cyberui.lua"):readSetting("cover_fit")
end

H.step(1, function()
    Settings.save("cover_style", "image")
    Settings.save("library_view", "grid")
    covers()
end)
H.step(S, function()
    H.check(Covers.fit() == "contain", "covers are whole by default")
    H.shot("c01-settings")
end)
for _i, f in ipairs({ { "Whole cover", "contain" }, { "Stretch", "stretch" }, { "Fill and crop", "fill" } }) do
    H.step(S, covers)
    H.step(S, function()
        H.tap(f[1])
        H.check(Covers.fit() == f[2] and saved() == f[2], f[1] .. ": a tap chooses it and it is saved")
        H.app().go("library")
    end)
    H.step(S, function()
        local n, full = filled()
        H.check(n > 0 and (f[2] == "contain") == (full < n), f[1] .. ": " .. full .. " of " .. n .. " covers fill their frame")
        H.shot("c02-library-" .. f[2])
    end)
end
H.step(S, function()
    H.tap(nil, "forward")
end)
H.step(S, function()
    H.shot("c02-library-fill-2")   -- (with a book that has no cover)
    Settings.save("cover_style", "ascii")
    H.app().update()
end)
H.step(S, function()
    H.shot("c03-ascii-fill")
    Settings.save("cover_style", "image")
    H.app().go("home")
end)
H.step(S, function()
    H.shot("c04-home-fill")
    require("cyberui/actions").details(G_reader_settings:readSetting("home_dir") .. "/kniha04.epub")
end)
H.step(S, function()
    local n, full = filled()
    H.check(n == 1 and full == 0, "a book's own page shows the whole cover")
    H.shot("c05-details-fill")
end)
