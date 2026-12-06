-- core/history.lua — Historique de lecture, SÉPARÉ de la Bibliothèque.
--
-- Pourquoi : « Lectures récentes » (fiche de profil) ne lisait que la
-- Bibliothèque (core/db.lua), et DB.update ne fait que mettre à jour une
-- entrée existante. Une œuvre lue sans être en bibliothèque ne laissait donc
-- aucune trace. Ici, on garde les dernières œuvres ouvertes dans un fichier à
-- part, sans jamais toucher à la Bibliothèque (aucun ajout, aucun favori).
--
-- Stocké dans : <réglages koreader>/sefirah/history.json
-- Format      : { items = { { source_id, path, title, cover, last_read_at }, ... } }
--               (le plus récent d'abord, plafonné à History.MAX).

local DataStorage = require("datastorage")
local ok_lfs, lfs = pcall(require, "libs/libkoreader-lfs")
if not ok_lfs then lfs = require("lfs") end
local ok_json, JSON = pcall(require, "rapidjson")
if not ok_json then JSON = require("json") end

local History = {}

History.MAX = 30   -- nombre maximal d'œuvres gardées

local dir  = DataStorage:getSettingsDir() .. "/sefirah"
local path = dir .. "/history.json"
local _data = nil  -- chargé à la demande

local function ensure_dir()
    if lfs.attributes(dir, "mode") ~= "directory" then lfs.mkdir(dir) end
end

local function load()
    if _data then return _data end
    local items = {}
    local f = io.open(path, "r")
    if f then
        local raw = f:read("*all")
        f:close()
        local ok, parsed = pcall(JSON.decode, raw)
        if ok and type(parsed) == "table" and type(parsed.items) == "table" then
            for _, it in ipairs(parsed.items) do
                if type(it) == "table" and it.source_id and it.path then
                    items[#items + 1] = it
                end
            end
        end
    end
    _data = { items = items }
    return _data
end

-- Écriture immédiate via fichier temporaire puis renommage : un arrêt brutal
-- ne peut pas laisser un fichier à moitié écrit (le fichier est minuscule et
-- n'est écrit qu'à l'ouverture d'un chapitre, donc pas besoin de différer).
local function save()
    if not _data then return false end
    ensure_dir()
    local tmp = path .. ".tmp"
    local f = io.open(tmp, "w")
    if not f then return false end
    local ok, encoded = pcall(JSON.encode, _data)
    if not ok then f:close(); os.remove(tmp); return false end
    f:write(encoded)
    f:close()
    if not os.rename(tmp, path) then
        os.remove(tmp)
        return false
    end
    return true
end

-- Note qu'une œuvre vient d'être ouverte en lecture.
--   source_id : id de la source ("animesama", "royalroad"…)
--   novel     : table de l'œuvre { path, name|title, cover }
-- Sans effet si l'œuvre est déjà en Bibliothèque (c'est elle qui porte alors
-- la date de dernière lecture, cf. DB.update).
function History.touch(source_id, novel)
    if type(novel) ~= "table" or not source_id then return false end
    local npath = novel.path
    if type(npath) ~= "string" or npath == "" then return false end

    local okdb, DB = pcall(require, "core.db")
    if okdb and DB and DB.find and DB.find(source_id, npath) then return false end

    local title = novel.name or novel.title
    local cover = novel.cover
    local data  = load()
    local items = data.items

    local entry
    for i, it in ipairs(items) do
        if it.source_id == source_id and it.path == npath then
            entry = table.remove(items, i)
            break
        end
    end
    entry = entry or { source_id = source_id, path = npath }
    if type(title) == "string" and title ~= "" then entry.title = title end
    if type(cover) == "string" and cover ~= "" then entry.cover = cover end
    entry.last_read_at = os.time()
    table.insert(items, 1, entry)

    while #items > History.MAX do table.remove(items) end
    return save()
end

function History.getAll()
    return load().items
end

-- Liste fusionnée pour « Lectures récentes » : œuvres de la Bibliothèque ayant
-- une date de lecture + œuvres de l'historique. Une même œuvre n'apparaît
-- qu'une fois (la date la plus récente gagne). Plus récentes d'abord.
function History.recentList(max)
    local best = {}   -- clé "source|chemin" -> entrée
    local function consider(n)
        local t = tonumber(n.last_read_at)
        if not t or not n.source_id or not n.path then return end
        local key = tostring(n.source_id) .. "|" .. tostring(n.path)
        local cur = best[key]
        if not cur or t > cur.last_read_at then
            best[key] = {
                source_id = n.source_id, path = n.path,
                title = n.title or n.name or "", cover = n.cover,
                last_read_at = t,
            }
        elseif cur and (not cur.title or cur.title == "") and (n.title or n.name) then
            cur.title = n.title or n.name
        end
    end

    local okdb, DB = pcall(require, "core.db")
    if okdb and DB and DB.getAll then
        for _, n in ipairs(DB.getAll()) do consider(n) end
    end
    for _, n in ipairs(History.getAll()) do consider(n) end

    local list = {}
    for _, v in pairs(best) do list[#list + 1] = v end
    table.sort(list, function(a, b)
        if a.last_read_at ~= b.last_read_at then return a.last_read_at > b.last_read_at end
        return (a.title or "") < (b.title or "")   -- ordre stable à date égale
    end)
    if max and #list > max then
        for i = #list, max + 1, -1 do list[i] = nil end
    end
    return list
end

-- Favoris = œuvres suivies dans la Bibliothèque, les plus récemment ajoutées d'abord.
function History.favoritesList(max)
    local list = {}
    local okdb, DB = pcall(require, "core.db")
    if okdb and DB and DB.getAll then
        for _, n in ipairs(DB.getAll()) do
            if n.source_id and n.path then
                list[#list + 1] = {
                    source_id = n.source_id, path = n.path,
                    title = n.title or n.name or "", cover = n.cover,
                    last_read_at = tonumber(n.tracked_at) or 0,
                }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.last_read_at ~= b.last_read_at then return a.last_read_at > b.last_read_at end
        return (a.title or "") < (b.title or "")
    end)
    if max and #list > max then
        for i = #list, max + 1, -1 do list[i] = nil end
    end
    return list
end

-- Mode choisi pour la fiche de profil : "recent" (défaut tant que rien n'est choisi) ou "favorites".
function History.profileMode()
    local ok, S = pcall(require, "sefirah_settings")
    local m = ok and S:get("profile_books_mode") or nil
    return m == "favorites" and "favorites" or "recent"
end

function History.profileList(max)
    if History.profileMode() == "favorites" then return History.favoritesList(max) end
    return History.recentList(max)
end

return History
