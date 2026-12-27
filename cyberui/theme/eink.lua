-- Colour schemes on a screen without colour. Told apart by hue, their roles can
-- turn into nearly the same grey: quiet text as bright as plain text, soft
-- buttons and dividers lost in the page, a yellow accent that cannot be read.
-- This moves such greys, and only those, until each role is as distinct as in
-- Mono, the scheme made for e-ink. All results are among the 16 greys e-ink has.

local Color = require("cyberui/theme/color")

local Eink = {}

local STEP = 17   -- between two of the 16 greys

-- The least contrast of each role; Mono's own light palette has about these.
Eink.INK, Eink.ACCENT, Eink.MUTED, Eink.LINE, Eink.SOFT = 12, 5.5, 4.5, 1.9, 1.35
Eink.APART = 1.8          -- between quiet and plain text
Eink.ACCENT_ON_SOFT = 4.5 -- accent text on a soft button

local function grey(v) return { v, v, v } end
local function contrast(a, b) return Color.contrast(grey(a), grey(b)) end

-- The nearest of the 16 greys.
local function snap(v)
    return math.floor(v / STEP + 0.5) * STEP
end

-- Move `v` by `step` until ok(v), or as far as the greys go.
local function move(v, step, ok)
    while not ok(v) and v + step >= 0 and v + step <= 255 do v = v + step end
    return v
end

-- The greys of a palette ({ role = {g, g, g} }) with every role distinct.
function Eink.adapt(seen)
    local bg = seen.bg[1] < 128 and 0 or 255
    local away = bg == 0 and STEP or -STEP   -- from the page towards the text
    local function atLeast(v, ratio)
        return move(snap(v), away, function(g) return contrast(g, bg) >= ratio end)
    end
    local ink = atLeast(seen.ink[1], Eink.INK)
    local soft = atLeast(seen.soft[1], Eink.SOFT)
    local line = move(atLeast(seen.line[1], Eink.LINE), away, function(g) return math.abs(g - soft) >= STEP end)
    local function accent(v)
        return move(atLeast(v, Eink.ACCENT), away, function(g) return contrast(g, soft) >= Eink.ACCENT_ON_SOFT end)
    end
    -- quiet text: brought back towards the page when it is as strong as the ink
    local muted = move(atLeast(seen.muted[1], Eink.MUTED), -away, function(g)
        return contrast(g, ink) >= Eink.APART or contrast(g - away, bg) < Eink.MUTED
    end)
    return { bg = grey(bg), ink = grey(ink), muted = grey(muted), line = grey(line), soft = grey(soft),
        accent = grey(accent(seen.accent[1])), accent2 = grey(accent(seen.accent2[1])) }
end

return Eink
