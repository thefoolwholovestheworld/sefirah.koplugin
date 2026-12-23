-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.

-- core/adult.lua — filtre « contenu +18 » (valable pour TOUTES les extensions).
-- Réglage « adult_filter » : activé par défaut (nil compte comme activé).
-- Une œuvre est jugée adulte si une source la marque comme telle (adult / is_adult / nsfw /
-- is_nsfw), ou si son titre, ses genres ou ses tags contiennent un des termes ci-dessous.
-- Les termes sont cherchés comme mots entiers (« adult » ne touche pas « adulthood »).
local Adult = {}

-- Termes (en minuscules, SANS accents : « Erótico » est lu « erotico »). Pour en ajouter
-- ou en retirer, modifier cette liste.
local TERMS = {
    "18+", "+18", "r18", "r-18", "r 18", "nsfw", "hentai", "smut", "xxx", "porn", "porno",
    "pornographic", "erotic", "erotica", "erotico", "erotique", "adult", "adults", "adulte",
    "adultes", "adulto", "adultos", "mature", "maduro", "madura", "sexual", "sexo", "sexuel",
    "ecchi", "sexual content", "contenu adulte", "contenido adulto", "conteudo adulto",
}

local FLAGS = { "adult", "is_adult", "nsfw", "is_nsfw", "isAdult", "isNsfw" }

local WORDS = {}
for _, t in ipairs(TERMS) do WORDS[t] = true end

-- Réglage : true = contenu +18 bloqué (défaut).
function Adult.blocked()
    local ok, S = pcall(require, "sefirah_settings")
    if not ok or type(S) ~= "table" then return true end
    local ok2, v = pcall(S.get, S, "adult_filter")
    return not (ok2 and v == false)
end

-- Minuscules sans accents (l'UTF-8 n'est pas géré par string.lower).
local ACCENTS = {
    ["á"]="a", ["à"]="a", ["â"]="a", ["ä"]="a", ["ã"]="a", ["é"]="e", ["è"]="e", ["ê"]="e", ["ë"]="e",
    ["í"]="i", ["ì"]="i", ["î"]="i", ["ï"]="i", ["ó"]="o", ["ò"]="o", ["ô"]="o", ["ö"]="o", ["õ"]="o",
    ["ú"]="u", ["ù"]="u", ["û"]="u", ["ü"]="u", ["ñ"]="n", ["ç"]="c",
    ["Á"]="a", ["À"]="a", ["Â"]="a", ["Ä"]="a", ["Ã"]="a", ["É"]="e", ["È"]="e", ["Ê"]="e", ["Ë"]="e",
    ["Í"]="i", ["Ì"]="i", ["Î"]="i", ["Ï"]="i", ["Ó"]="o", ["Ò"]="o", ["Ô"]="o", ["Ö"]="o", ["Õ"]="o",
    ["Ú"]="u", ["Ù"]="u", ["Û"]="u", ["Ü"]="u", ["Ñ"]="n", ["Ç"]="c",
}
local function fold(text)
    return (text:gsub("[\195][\128-\191]", function(c) return ACCENTS[c] end):lower())
end

-- Le texte contient-il un des termes, comme mot entier ?
local function has_term(text)
    if type(text) ~= "string" or text == "" then return false end
    local s = " " .. fold(text):gsub("[%s,;/|()%[%]{}!¡?¿\"“”]+", " ") .. " "
    for t in pairs(WORDS) do
        local a, b = s:find(t, 1, true)
        while a do
            local before, after = s:sub(a - 1, a - 1), s:sub(b + 1, b + 1)
            local lb = before:match("[%w_]") ~= nil and t:sub(1, 1):match("[%w]") ~= nil
            local la = after:match("[%w_]") ~= nil and t:sub(-1):match("[%w]") ~= nil
            if not lb and not la then return true end
            a, b = s:find(t, b + 1, true)
        end
    end
    return false
end

local function list_has_term(v)
    if type(v) == "string" then return has_term(v) end
    if type(v) == "table" then
        for _, x in pairs(v) do
            if type(x) == "table" then x = x.name or x.title or x.label or x.id end
            if list_has_term(x) then return true end
        end
    end
    return false
end

-- Une carte d'œuvre (liste Parcourir / résultat de recherche) est-elle adulte ?
function Adult.isAdult(nv)
    if type(nv) ~= "table" then return false end
    for _, k in ipairs(FLAGS) do
        local v = nv[k]
        if v == true or v == 1 or v == "true" or v == "1" then return true end
    end
    if has_term(nv.name) or has_term(nv.title) then return true end
    if list_has_term(nv.genres) or list_has_term(nv.tags) or list_has_term(nv.genre)
       or list_has_term(nv.categories) or list_has_term(nv.badges) or list_has_term(nv.rating) then
        return true
    end
    return false
end

-- ── Vérification sur la fiche (sources dont les cartes n'ont ni genres ni drapeau) ──
-- Une source qui déclare `ext.adultDeep = true` et sait lire une fiche (`ext:parseNovelMeta`) est
-- vérifiée sur ses genres. Les fiches sont lues EN PARALLÈLE (sous-processus, comme les couvertures)
-- et le verdict est gardé sur la liseuse : une œuvre n'est lue qu'une fois.
-- Une fiche illisible (réseau) n'a pas de verdict : l'œuvre reste masquée cette fois-ci et sera
-- relue la prochaine fois (le filtre est strict : dans le doute, on masque).
local BATCH, BATCH_TIMEOUT = 8, 25
local cache, cache_file, vdir

local function sdir()
    local ok, d = pcall(function() return require("datastorage"):getSettingsDir() .. "/sefirah" end)
    return ok and d or nil
end

local function open_cache()
    if cache then return cache end
    cache = {}
    pcall(function()
        local LuaSettings = require("luasettings")
        cache_file = LuaSettings:open(sdir() .. "/adult_cache.lua")
        local saved = cache_file:readSetting("verdicts")
        if type(saved) == "table" then cache = saved end
    end)
    return cache
end

function Adult.flush()
    if cache_file and cache then
        pcall(function() cache_file:saveSetting("verdicts", cache); cache_file:flush() end)
    end
end

local function verdict_dir()
    if vdir then return vdir end
    local d = sdir()
    if not d then return nil end
    pcall(function()
        local lfs = require("libs/libkoreader-lfs")
        if lfs.attributes(d, "mode") ~= "directory" then lfs.mkdir(d) end
        if lfs.attributes(d .. "/adult_verdicts", "mode") ~= "directory" then lfs.mkdir(d .. "/adult_verdicts") end
    end)
    vdir = d .. "/adult_verdicts"
    return vdir
end

local function vfile(dir, key)
    return dir .. "/" .. key:gsub("[^%w]", "_"):sub(1, 150)
end

local function deep_capable(ext, nv)
    return type(ext) == "table" and ext.adultDeep and type(ext.parseNovelMeta) == "function"
        and type(nv) == "table" and nv.path
end

local function meta_is_adult(m)
    return Adult.isAdult({ name = m.name, genres = m.genres, tags = m.tags,
                           genre = m.genre, categories = m.categories, is_adult = m.is_adult })
end

local function genres_text(m)
    local out = {}
    for _, g in ipairs(type(m.genres) == "table" and m.genres or {}) do
        out[#out + 1] = type(g) == "table" and tostring(g.name or g.label or g.id) or tostring(g)
    end
    return table.concat(out, ", ")
end

local function key_of(ext, nv) return tostring(ext.id or "") .. "|" .. tostring(nv.path) end

-- Lit les fiches des œuvres sans verdict (en parallèle) et remplit le cache.
local function resolve(ext, items)
    local c = open_cache()
    local dir = verdict_dir()
    local todo = {}
    for _, nv in ipairs(items) do
        if c[key_of(ext, nv)] == nil then todo[#todo + 1] = { key = key_of(ext, nv), path = nv.path } end
    end
    if #todo == 0 then return end
    local ok_p, Parallel = pcall(require, "core.parallel")
    if ok_p and dir and Parallel.available() then
        local i = 1
        while i <= #todo do
            local jobs, batch = {}, {}
            for k = i, math.min(i + BATCH - 1, #todo) do
                local t = todo[k]
                batch[#batch + 1] = t
                jobs[#jobs + 1] = function()
                    local ok, m = pcall(ext.parseNovelMeta, ext, t.path)
                    if ok and type(m) == "table" then
                        local f = io.open(vfile(dir, t.key), "w")
                        if f then
                            f:write(meta_is_adult(m) and "1" or "0", "\n", genres_text(m))
                            f:close()
                        end
                    end
                end
            end
            Parallel.runAndWait(jobs, BATCH_TIMEOUT)
            for _, t in ipairs(batch) do
                local f = io.open(vfile(dir, t.key), "r")
                if f then
                    local v, g = f:read("*l"), f:read("*a")
                    f:close()
                    os.remove(vfile(dir, t.key))
                    if v == "1" or v == "0" then
                        c[t.key] = (v == "1")
                        pcall(function() require("logger").info("Sefirah/Adult", t.key, v, g) end)
                    end
                end
            end
            i = i + BATCH
        end
    else
        -- Pas de sous-processus : lecture une par une (4 au plus, sinon trop lent).
        for k = 1, math.min(4, #todo) do
            local t = todo[k]
            local ok, m = pcall(ext.parseNovelMeta, ext, t.path)
            if ok and type(m) == "table" then c[t.key] = meta_is_adult(m) end
        end
    end
end

-- Comme isAdult, mais lit aussi la fiche quand la source le permet. Une œuvre dont la fiche
-- reste illisible est considérée comme adulte (filtre strict).
function Adult.isAdultDeep(ext, nv)
    if Adult.isAdult(nv) then return true end
    if not deep_capable(ext, nv) then return false end
    resolve(ext, { nv })
    Adult.flush()
    return open_cache()[key_of(ext, nv)] ~= false
end

-- Retire les œuvres adultes d'une liste (fiche comprise, si la source le permet).
-- Renvoie (liste, nombre_retiré).
function Adult.filterDeep(ext, list)
    if type(list) ~= "table" or not Adult.blocked() then return list, 0 end
    local pending = {}
    for _, nv in ipairs(list) do
        if not Adult.isAdult(nv) and deep_capable(ext, nv) then pending[#pending + 1] = nv end
    end
    if #pending > 0 then resolve(ext, pending); Adult.flush() end
    local out, removed, c = {}, 0, open_cache()
    for _, nv in ipairs(list) do
        local bad = Adult.isAdult(nv)
        if not bad and deep_capable(ext, nv) then bad = c[key_of(ext, nv)] ~= false end
        if bad then removed = removed + 1 else out[#out + 1] = nv end
    end
    return out, removed
end

-- Retire les œuvres adultes d'une liste si le filtre est actif.
-- Renvoie (liste, nombre_retiré).
function Adult.filter(list)
    if type(list) ~= "table" or not Adult.blocked() then return list, 0 end
    local out, removed = {}, 0
    for _, nv in ipairs(list) do
        if Adult.isAdult(nv) then removed = removed + 1 else out[#out + 1] = nv end
    end
    return out, removed
end

return Adult
