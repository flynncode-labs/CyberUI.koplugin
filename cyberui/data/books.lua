-- Facts about book files: title, authors, series and description from
-- CoverBrowser's cache, reading state from KOReader's book list cache. Books
-- the cache has not seen are read in the background and reported when done.

local BookList = require("ui/widget/booklist")
local CustomProps = require("cyberui/data/customprops")
local DocumentRegistry = require("document/documentregistry")
local Settings = require("cyberui/settings")
local UIManager = require("ui/uimanager")
local util = require("util")
local _ = require("cyberui/gettext")

local Books = {}

-- Counts the times a book's facts were dropped, so a cache of results built
-- from them can tell it is out of date.
Books.revision = 0

local info_cache = {}     -- path -> facts
local waiting = {}        -- path -> true while queued for extraction
local on_extracted = {}   -- callbacks for when background extraction ends
local polling = false

-- CoverBrowser's book info cache, or nil when that plugin is off.
local function bim()
    local ok, m = pcall(require, "bookinfomanager")
    return ok and m or nil
end

-- Is this file something KOReader can open?
function Books.isBook(path)
    return DocumentRegistry:hasProvider(path) and true or false
end

-- A title made from the file name, for books not read yet.
local function fileTitle(path)
    local _dir, name = util.splitFilePathName(path)
    return (name:gsub("%.[^.]+$", ""):gsub("[_]+", " "))
end

-- First author from CoverBrowser's newline separated list.
local function firstAuthor(authors)
    if not authors or authors == "" then return nil end
    return authors:match("^[^\n]+")
end

-- The genres in a keywords text: one per line (or separated by semicolons).
function Books.genres(keywords)
    local out, seen = {}, {}
    for part in (keywords or ""):gmatch("[^\n;]+") do
        local g = util.trim(part)
        if g ~= "" and not seen[g:lower()] then
            seen[g:lower()] = true
            out[#out + 1] = g
        end
    end
    return out
end

-- The details the book itself holds, from CoverBrowser's cache.
local function original(bi)
    return {
        title = bi.title, authors = bi.authors, series = bi.series, series_index = bi.series_index,
        keywords = bi.keywords, language = bi.language, description = bi.description, pages = bi.pages,
    }
end

-- Lay the reader's own changes over a book's details.
local function withCustom(info, path)
    local custom = CustomProps.read(path)
    for key, value in pairs(custom) do
        if key == "title" and value ~= "" then info.title = value
        elseif key == "authors" then info.authors, info.author = value, firstAuthor(value)
        elseif key == "series_index" then info.series_index = tonumber(value) or value
        else info[key] = value end
    end
    info.genres = Books.genres(info.keywords)
    info.custom = custom
    return info
end

-- Title, author, series, genres, pages and description of a book. `custom`
-- holds what the reader changed, `original` what the book itself says.
function Books.info(path)
    local info = info_cache[path]
    if info then return info end
    local m = bim()
    local bi = m and m:getBookInfo(path, false)
    if bi and bi.has_meta then
        info = {
            path = path,
            title = (bi.title and bi.title ~= "") and bi.title or fileTitle(path),
            author = firstAuthor(bi.authors),
            authors = bi.authors,
            series = bi.series,
            series_index = bi.series_index,
            keywords = bi.keywords,
            pages = bi.pages,
            description = bi.description,
            language = bi.language,
            no_cover = bi.cover_fetched == "Y" and not bi.has_cover,   -- looked for, and none found
            original = original(bi),
            known = true,
        }
    else
        info = { path = path, title = fileTitle(path), known = bi ~= nil }
        if not bi and m then Books.queue(path) end
    end
    info_cache[path] = withCustom(info, path)
    return info_cache[path]
end

-- What is already known of a book (Books.info's answer if it was asked
-- before), without looking anything up; nil when nothing is.
function Books.known(path)
    return info_cache[path]
end

-- Only the status of `Books.state` (no table made: filters ask it of every book).
function Books.status(path)
    local bi = BookList.getBookInfo(path)
    if not bi.been_opened or bi.status == "new" then return "new" end
    return bi.status or "reading"
end

-- Reading state: { status, percent, pages, opened, annotated }. Status is
-- "new", "reading", "complete" or "abandoned". "new" is a book never opened or
-- one the reader marked unread (KOReader sets reading again when it is opened).
function Books.state(path)
    local bi = BookList.getBookInfo(path)
    if not bi.been_opened or bi.status == "new" then return { status = "new", percent = 0, opened = bi.been_opened or false } end
    local status = bi.status or "reading"
    local percent = bi.percent_finished or 0
    if status == "complete" then percent = 1 end
    return { status = status, percent = percent, pages = bi.pages, opened = true, annotated = bi.has_annotations }
end

-- A book's status in a word, or how far along it is; whatever the badge
-- setting says.
function Books.statusText(path)
    local st = Books.state(path)
    if st.status == "new" then return _("UNREAD") end
    if st.status == "complete" then return _("DONE") end
    if st.status == "abandoned" then return _("HOLD") end
    return string.format("%d%%", math.floor(st.percent * 100 + 0.5))
end

-- What the library marks on books: "off" (nothing), "started" (progress, done
-- and on hold; the default) or "all" (unread ones too).
function Books.marks()
    local m = Settings.get("book_badges")
    return (m == "off" or m == "all") and m or "started"
end

-- How far along a started book is (0 to 1), to draw on its cover; nil when it
-- is not being read, has no progress yet or marks are off.
function Books.progress(path)
    if Books.marks() == "off" then return nil end
    local st = Books.state(path)
    return st.status == "reading" and st.percent > 0 and st.percent or nil
end

-- Progress as text; a started book never says 0%.
function Books.percentText(progress)
    return string.format("%d%%", math.max(1, math.floor(progress * 100 + 0.5)))
end

-- The small badge on a book's cover: its text and style ("on" stands out,
-- "quiet" is only an outline), or nil. A started book has its progress instead.
function Books.badge(path)
    local marks = Books.marks()
    if marks == "off" then return nil end
    local status = Books.status(path)
    if status == "complete" then return _("DONE") end
    if status == "abandoned" then return _("HOLD"), "quiet" end
    if marks ~= "all" or Books.progress(path) then return nil end
    if status == "new" then return _("UNREAD"), "on" end
    return _("READING")
end

-- A book's mark as text, for a list row: its progress or its badge, or nil.
function Books.mark(path)
    local progress = Books.progress(path)
    if progress then return Books.percentText(progress) end
    return (Books.badge(path))
end

-- Forget what is known about a book (it was just read, moved or changed).
function Books.forget(path)
    Books.revision = Books.revision + 1
    info_cache[path] = nil
    BookList.resetBookInfoCache(path)
end

-- Check every second whether background extraction has ended.
local function poll()
    local m = bim()
    if m and m:isExtractingInBackground() then
        UIManager:scheduleIn(1, poll)
        return
    end
    polling = false
    local done = {}
    if next(waiting) then Books.revision = Books.revision + 1 end
    for path in pairs(waiting) do
        info_cache[path] = nil
        done[#done + 1] = path
    end
    waiting = {}
    local callbacks = on_extracted
    on_extracted = {}
    for _i, fn in ipairs(callbacks) do fn(done) end
end

-- Ask CoverBrowser to read a book's details in the background (batched to
-- the next tick so a whole screen's books go together).
function Books.queue(path)
    if waiting[path] then return end
    waiting[path] = true
    if polling then return end
    polling = true
    UIManager:nextTick(function()
        local m = bim()
        if not m then polling = false; return end
        local files = {}
        for p in pairs(waiting) do
            files[#files + 1] = { filepath = p, cover_specs = { max_cover_w = 600, max_cover_h = 900 } }
        end
        m:extractInBackground(files)
        UIManager:scheduleIn(1, poll)
    end)
end

-- Call fn(paths) once the books queued now have been read.
function Books.whenExtracted(fn)
    if next(waiting) then on_extracted[#on_extracted + 1] = fn end
end

return Books
