-- Book covers scaled to the size they are shown at, from CoverBrowser's cache.
-- Scaled covers are kept in a small most-recently-used cache so screens repaint
-- without decoding or scaling again.

local Blitbuffer = require("ffi/blitbuffer")
local RenderImage = require("ui/renderimage")
local Books = require("cyberui/data/books")
local Settings = require("cyberui/settings")

local Covers = {}

Covers.revision = 0   -- counts covers forgotten (one may look different now)

local MAX = 36
local cache = {}   -- key -> { bb, used }
local count = 0
local tick = 0

-- CoverBrowser's book info cache, or nil.
local function bim()
    local ok, m = pcall(require, "bookinfomanager")
    return ok and m or nil
end

-- Drop the least recently used cover.
local function evict()
    local oldest, oldest_key
    for k, e in pairs(cache) do
        if not oldest or e.used < oldest then oldest, oldest_key = e.used, k end
    end
    if oldest_key then
        if cache[oldest_key].bb then cache[oldest_key].bb:free() end
        cache[oldest_key] = nil
        count = count - 1
    end
end

-- How a cover sits in its frame: whole, with room left beside it; filling the
-- frame with its edges cropped; or stretched to the frame's proportions.
local FITS = { contain = true, fill = true, stretch = true }

-- The cover fit setting, "contain" when unset. Readers who stretched covers
-- before there was a third way keep that. With `whole` true (a book's own page)
-- a cover that would be cropped is shown whole; with `whole` one of the fits, it
-- is that one whatever the setting (the active book on home always fills).
function Covers.fit(whole)
    if FITS[whole] then return whole end
    local f = Settings.get("cover_fit")
    if not FITS[f] then f = Settings.get("cover_stretch", false) and "stretch" or "contain" end
    return whole and f == "fill" and "contain" or f
end

-- The middle of `img` (freed here) in the proportions of w x h, scaled to
-- exactly w x h. The part is cut out before scaling, without a copy.
local function crop(img, w, h)
    local cw, ch = img:getWidth(), img:getHeight()
    local scale = math.max(w / cw, h / ch)
    local pw = math.max(1, math.min(cw, math.floor(w / scale + 0.5)))
    local ph = math.max(1, math.min(ch, math.floor(h / scale + 0.5)))
    local x, y = math.floor((cw - pw) / 2), math.floor((ch - ph) / 2)
    local part = img:viewport(x, y, pw, ph)
    local bb = RenderImage:scaleBlitBuffer(part, w, h, false)
    if bb == part then
        -- already that size, and it must outlive img (part:copy() would read
        -- whole rows of img, past its end)
        bb = Blitbuffer.new(pw, ph, img:getType())
        bb:blitFrom(img, 0, 0, x, y, pw, ph)
    end
    img:free()
    return bb
end

-- `img` (freed here) scaled into w x h the way `how` (a cover fit) says.
local function scaled(img, w, h, how)
    if how == "fill" then return crop(img, w, h) end
    local nw, nh = w, h
    if how == "contain" then
        local cw, ch = img:getWidth(), img:getHeight()
        local scale = math.min(w / cw, h / ch)
        nw, nh = math.max(1, math.floor(cw * scale)), math.max(1, math.floor(ch * scale))
    end
    return RenderImage:scaleBlitBuffer(img, nw, nh, true)
end

-- Keep a scaled cover (or that there is none) under its key.
local function keep(key, bb)
    if count >= MAX then evict() end
    cache[key] = { bb = bb or false, used = tick }
    count = count + 1
    return bb
end

-- The cover of `path` scaled into w x h as the cover fit says (`whole`: see
-- Covers.fit), or nil when there is none.
function Covers.get(path, w, h, whole)
    local how = Covers.fit(whole)
    local key = path .. "|" .. w .. "|" .. h .. "|" .. how
    tick = tick + 1
    local e = cache[key]
    if e then e.used = tick; return e.bb end
    -- a book CoverBrowser already looked through and found no cover in needs no look in its cache
    local info = Books.known(path)
    if info and info.no_cover then return nil end
    local m = bim()
    local bi = m and m:getBookInfo(path, true)
    local bb
    if bi and bi.cover_bb then
        bb = scaled(bi.cover_bb, w, h, how)
    end
    return keep(key, bb)
end

-- The picture in image file `file` (a cover a plugin keeps itself) scaled like a
-- book's, or nil. A file that is not there yet is asked for again next time.
function Covers.file(file, w, h, whole)
    local how = Covers.fit(whole)
    local key = file .. "|" .. w .. "|" .. h .. "|" .. how
    tick = tick + 1
    local e = cache[key]
    if e then e.used = tick; return e.bb end
    if require("libs/libkoreader-lfs").attributes(file, "mode") ~= "file" then return nil end
    local ok, img = pcall(RenderImage.renderImageFile, RenderImage, file, false)
    return keep(key, ok and img and scaled(img, w, h, how) or nil)
end

-- Forget the covers of one book, or all of them; `missing_only`: only where
-- none was found (one may have been extracted since).
function Covers.forget(path, missing_only)
    Covers.revision = Covers.revision + 1
    for k, e in pairs(cache) do
        if (not path or k:sub(1, #path + 1) == path .. "|") and not (missing_only and e.bb) then
            if e.bb then e.bb:free() end
            cache[k] = nil
            count = count - 1
        end
    end
end

return Covers
