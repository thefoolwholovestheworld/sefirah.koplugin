-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.

-- core/notifs.lua — historique des notifications (cloche de la barre de titre).

local Notifs = {}
local MAX = 60

local function Settings() return require("sefirah_settings") end

function Notifs.list()
    local t = Settings():get("notifications")
    return type(t) == "table" and t or {}
end

local function save(t) Settings():set("notifications", t) end

-- n = { text, key (facultatif, évite les doublons), source_id, path, screen }
-- Ne lève jamais d'erreur : une notification ratée ne doit rien interrompre.
function Notifs.add(n)
    if _G.__sefirah_in_child then return end
    pcall(function()
        local old = Notifs.list()
        if n.key then
            for _, e in ipairs(old) do
                if e.key == n.key then return end
            end
            local seen = Settings():get("notif_seen")
            seen = type(seen) == "table" and seen or {}
            if seen[n.key] then return end
            seen[n.key] = os.time()
            local keys = {}
            for k in pairs(seen) do keys[#keys + 1] = k end
            if #keys > 300 then
                table.sort(keys, function(a, b) return seen[a] < seen[b] end)
                for i = 1, #keys - 300 do seen[keys[i]] = nil end
            end
            Settings():set("notif_seen", seen)
        end
        local new = { {
            text = n.text, key = n.key, source_id = n.source_id, path = n.path,
            screen = n.screen, time = os.time(), unread = true,
        } }
        for i = 1, math.min(#old, MAX - 1) do new[#new + 1] = old[i] end
        save(new)
    end)
end

function Notifs.hasUnread()
    for _, e in ipairs(Notifs.list()) do
        if e.unread then return true end
    end
    return false
end

function Notifs.markAllRead()
    local t = Notifs.list()
    for _, e in ipairs(t) do e.unread = false end
    save(t)
end

function Notifs.clear() save({}) end

return Notifs
