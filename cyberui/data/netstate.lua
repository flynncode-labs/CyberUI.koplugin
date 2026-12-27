-- What this device itself says about its network, for the top bar: signal
-- strength, address, whether an SSH server listens and whether a VPN tunnel is
-- up. Everything is read from the system's own files and calls: no shell, no
-- packets. So these are local states, never a promise that something answers
-- from outside. A state that cannot be read is nil, not "off".

local ffi = require("ffi")
local lfs = require("libs/libkoreader-lfs")

local Netstate = {}

Netstate.ROOT = ""      -- goes before /proc and /sys (the tests put their own files there)

-- Ports an SSH server listens on: the standard one, and the one KOReader's own
-- SSH plugin starts with (its setting, when changed, is added).
local SSH_PORTS = { 22, 2222 }

local TCP_LISTEN = "0A"   -- the state column of /proc/net/tcp
local IFF_UP = 1          -- the lowest bit of an interface's flags
local SIGNAL_KEEP = 30    -- seconds a signal reading is kept (every screen has the bar)

local ENOENT, ENOTDIR = 2, 20   -- how the system says "there is no such file"

-- A whole small system file, or nil and whether that is because there is no such
-- file (and not because it cannot be read).
local function read(path)
    local f, _err, code = io.open(Netstate.ROOT .. path, "r")
    if not f then return nil, code == ENOENT or code == ENOTDIR end
    local s = f:read("*a")
    f:close()
    return s, false
end

-- The name of the Wi-Fi interface.
local function wifiName()
    local ok, name = pcall(function() return require("ui/network/manager"):getNetworkInterfaceName() end)
    return ok and name or "wlan0"
end

---------------------------------------------------------------- signal

-- Kindle's Wi-Fi service answers "4/5" when asked for the signal; nil elsewhere.
local function kindleSignal()
    if not require("device"):isKindle() then return nil end
    local ok, lipc = pcall(require, "liblipclua")
    if not ok or not lipc then return nil end
    local opened, handle = pcall(lipc.init, "com.github.koreader.cyberui")
    if not opened or not handle then return nil end
    local got, s = pcall(handle.get_string_property, handle, "com.lab126.wifid", "signalStrength")
    pcall(handle.close, handle)
    return got and s or nil
end

-- "4/5" as a percentage, or nil.
function Netstate.fraction(s)
    local n, of = tostring(s or ""):match("^%s*(%d+)%s*/%s*(%d+)")
    n, of = tonumber(n), tonumber(of)
    if not n or of == 0 then return nil end
    return math.floor(math.min(1, n / of) * 100 + 0.5)
end

-- The signal in /proc/net/wireless as a percentage (-100 dBm is 0, -50 dBm or
-- better 100), or nil.
local function wirelessSignal(name)
    local s = read("/proc/net/wireless")
    for line in (s or ""):gmatch("[^\n]+") do
        local iface, level = line:match("^%s*(%S+):%s*%S+%s+%S+%s+(-?%d+)")
        level = tonumber(level)
        if iface == name and level and level < 0 then return math.max(0, math.min(100, 2 * (level + 100))) end
    end
    return nil
end

local signal, signal_at

-- Wi-Fi signal strength in percent, or nil when the device does not tell.
function Netstate.signal()
    local now = os.time()
    if not signal_at or now - signal_at >= SIGNAL_KEEP or now < signal_at then
        signal, signal_at = wirelessSignal(wifiName()) or Netstate.fraction(kindleSignal()), now
    end
    return signal
end

-- Forget the kept signal reading.
function Netstate.forget()
    signal_at = nil
end

---------------------------------------------------------------- address

-- The IPv4 address of an interface (the Wi-Fi one by default), or nil.
function Netstate.ip(name)
    name = name or wifiName()
    local ok, address = pcall(function()
        require("ffi/posix_h")
        local C = ffi.C
        local list = ffi.new("struct ifaddrs *[1]")
        if C.getifaddrs(list) == -1 then return nil end
        local found
        local at = list[0]
        while at ~= nil and not found do
            if at.ifa_addr ~= nil and ffi.string(at.ifa_name) == name and at.ifa_addr.sa_family == C.AF_INET then
                local host = ffi.new("char[?]", C.NI_MAXHOST)
                if C.getnameinfo(at.ifa_addr, ffi.sizeof("struct sockaddr_in"), host, C.NI_MAXHOST, nil, 0, C.NI_NUMERICHOST) == 0 then
                    found = ffi.string(host)
                end
            end
            at = at.ifa_next
        end
        C.freeifaddrs(list[0])
        return found
    end)
    return ok and address or nil
end

---------------------------------------------------------------- ssh

-- Does this address, as /proc/net/tcp writes it, only answer the device itself?
-- (127.x.x.x, also inside IPv6, and ::1; the bytes of each word are reversed.)
local function loopback(hex)
    if #hex == 8 then return hex:sub(7, 8) == "7F" end
    return hex == "00000000000000000000000001000000"
        or (hex:sub(1, 24) == "0000000000000000FFFF0000" and hex:sub(31, 32) == "7F")
end

-- The port an SSH server listens on, false when none does, nil when the system
-- does not tell. It looks for the listening port and not for KOReader's own SSH
-- switch, so a server started any other way counts too (and so would anything
-- else on such a port). "None" takes every table there is: one that cannot be
-- read may hide a server, one that does not exist is a protocol not in use.
function Netstate.ssh()
    local wanted = {}
    for _i, p in ipairs(SSH_PORTS) do wanted[p] = true end
    local own = G_reader_settings and tonumber(G_reader_settings:readSetting("SSH_port"))
    if own then wanted[own] = true end
    local tables, unread, found = 0, false, nil
    for _i, path in ipairs({ "/proc/net/tcp", "/proc/net/tcp6" }) do
        local s, missing = read(path)
        if s and s:find("local_address", 1, true) then
            tables = tables + 1
            for address, port, state in s:gmatch("%d+: (%x+):(%x+) %x+:%x+ (%x%x)") do
                local p = tonumber(port, 16)
                if state == TCP_LISTEN and wanted[p] and not loopback(address) and (not found or p < found) then found = p end
            end
        elseif not missing then
            unread = true
        end
    end
    if found then return found end
    if unread or tables == 0 then return nil end
    return false
end

---------------------------------------------------------------- vpn

-- The names in /sys/class/net, or nil when they cannot be listed.
local function interfaces()
    local dir = Netstate.ROOT .. "/sys/class/net"
    if lfs.attributes(dir, "mode") ~= "directory" then return nil end
    local names = {}
    local ok = pcall(function()
        for name in lfs.dir(dir) do
            if name ~= "." and name ~= ".." then names[#names + 1] = name end
        end
    end)
    return ok and names or nil
end

-- The WireGuard tunnel: "up" or "down" when its interface exists, "off" when
-- there is none, nil when the system does not tell. Kernel tunnels name their
-- type; ones run by a program are only known by a name like wg0. A tunnel "up"
-- is an interface switched on here, not a peer that answers. One that is up
-- decides; else anything that could not be read leaves the answer unknown.
function Netstate.vpn()
    local names = interfaces()
    if not names then return nil end
    local state, unread = "off", false
    for _i, name in ipairs(names) do
        local about, missing = read("/sys/class/net/" .. name .. "/uevent")
        if (about or ""):match("DEVTYPE=(%S+)") == "wireguard" or name:match("^wg") then
            local flags = tonumber((read("/sys/class/net/" .. name .. "/flags") or ""):match("^(0x%x+)%s*$") or "")
            if not flags then unread = true
            elseif flags % 2 == IFF_UP then return "up"
            else state = "down" end
        elseif not about and not missing then
            unread = true
        end
    end
    if unread then return nil end
    return state
end

---------------------------------------------------------------- name

-- The device's name on the network, or nil.
function Netstate.hostname()
    local s = (read("/proc/sys/kernel/hostname") or ""):match("%S+")
    return s ~= "(none)" and s or nil
end

return Netstate
