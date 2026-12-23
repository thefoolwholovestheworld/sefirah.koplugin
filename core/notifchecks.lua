-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.

-- core/notifchecks.lua — vérifications périodiques qui alimentent la cloche.

local UIManager = require("ui/uimanager")
local Notifs    = require("core.notifs")
local T         = require("core.i18n").T

local Checks = {}

local RELEASE_URL   = "https://api.github.com/repos/thefoolwholovestheworld/sefirah.koplugin/releases/latest"
local NET_EVERY     = 6 * 3600
local STREAK_HOUR   = 17

local function Settings() return require("sefirah_settings") end

local function newer(a, b)
    local x, y = {}, {}
    for v in tostring(a):gmatch("%d+") do x[#x + 1] = tonumber(v) end
    for v in tostring(b):gmatch("%d+") do y[#y + 1] = tonumber(v) end
    for i = 1, math.max(#x, #y) do
        if (x[i] or 0) ~= (y[i] or 0) then return (x[i] or 0) > (y[i] or 0) end
    end
    return false
end

-- ── Sans réseau ──────────────────────────────────────────────────────────────

local function quests()
    Notifs.add{ key = "quests:day:" .. os.date("%Y-%m-%d"), text = T("De nouvelles quêtes du jour sont disponibles") }
    Notifs.add{ key = "quests:week:" .. os.date("%Y-W%W"), text = T("De nouvelles quêtes de la semaine sont disponibles") }
end

local function streak()
    local d = Settings():get("community_progress")
    if type(d) ~= "table" or (tonumber(d.streak) or 0) < 2 then return end
    if tonumber(os.date("%H")) < STREAK_HOUR then return end
    if d.last_read_date ~= os.date("%Y-%m-%d", os.time() - 86400) then return end
    Notifs.add{ key = "streak:" .. os.date("%Y-%m-%d"),
        text = T("Ta série de %d jours s'arrête ce soir si tu ne lis pas"):format(d.streak) }
end

local function storage()
    local max = tonumber(Settings():get("manga_max_mb")) or 0
    if max <= 0 then return end
    local used = require("core.manga").usedBytes() / (1024 * 1024)
    if used < max * 0.9 then return end
    Notifs.add{ key = "storage:" .. os.date("%Y-W%W"),
        text = T("Stockage des mangas presque plein : %d Mo sur %d Mo"):format(math.floor(used), max) }
end

function Checks.local_()
    pcall(quests)
    pcall(streak)
    pcall(storage)
end

-- ── Avec réseau (une requête à la fois) ──────────────────────────────────────

local function release()
    local body = require("core.net").get(RELEASE_URL,
        { timeout = 6, deadline = 10, headers = { ["User-Agent"] = "Sefirah" } })
    local tag = body and body:match('"tag_name"%s*:%s*"([^"]+)"')
    if tag and newer(tag, _G.SEFIRAH_VERSION) then
        Notifs.add{ key = "release:" .. tag, text = T("Nouvelle version de Sefirah disponible : %s"):format(tag) }
    end
end

local function catalog()
    require("core.catalog").refresh()
end

-- sources/broken.json du site : { "broken": [ "id" ou { "id": … } ] }
local function broken()
    local base = tostring(Settings():get("hub_url") or "")
    local body = require("core.net").get(base .. "sources/broken.json", { timeout = 6, deadline = 10 })
    if not body then return end
    local ok, data = pcall(require("json").decode, body)
    if not ok or type(data) ~= "table" or type(data.broken) ~= "table" then return end
    local installed, down = {}, {}
    for _, id in ipairs(Settings():get("installed_sources") or {}) do installed[id] = true end
    local before = Settings():get("notif_broken") or {}
    local stamp = os.date("%Y-%m-%d")
    for _, e in ipairs(data.broken) do
        local id = type(e) == "table" and e.id or e
        if type(id) == "string" and installed[id] then
            down[id] = before[id] or stamp
            if not before[id] then
                Notifs.add{ key = "down:" .. id .. ":" .. stamp, source_id = id,
                    text = T("La source %s est en panne"):format(id) }
            end
        end
    end
    for id, since in pairs(before) do
        if not down[id] and installed[id] then
            Notifs.add{ key = "up:" .. id .. ":" .. since .. ":" .. stamp, source_id = id,
                text = T("La source %s fonctionne de nouveau"):format(id) }
        end
    end
    Settings():set("notif_broken", down)
end

local function social()
    if tostring(Settings():get("leaderboard_username") or "") == "" then return end
    local LB = require("core.leaderboard")
    pcall(LB.refreshFriends)
    pcall(LB.refreshFast, "general")
end

function Checks.run()
    Checks.local_()
    local online = false
    pcall(function() online = require("core.online").is_up() end)
    if not online then return end
    local last = tonumber(Settings():get("notif_checked_at")) or 0
    if os.time() >= last and os.time() - last < NET_EVERY then return end
    Settings():set("notif_checked_at", os.time())
    local steps, i = { release, catalog, broken, social }, 0
    local function nxt()
        i = i + 1
        if not steps[i] then return end
        local ok, err = pcall(steps[i])
        if not ok then require("logger").warn("Sefirah/notifs:", tostring(err)) end
        UIManager:scheduleIn(3, nxt)
    end
    UIManager:scheduleIn(8, nxt)
end

-- Boucle horaire : la série en danger doit arriver même sans rouvrir Sefirah.
function Checks.start()
    if _G.__sefirah_notif_loop then return end
    _G.__sefirah_notif_loop = true
    local function tick()
        pcall(Checks.run)
        UIManager:scheduleIn(3600, tick)
    end
    UIManager:scheduleIn(60, tick)
end

return Checks
