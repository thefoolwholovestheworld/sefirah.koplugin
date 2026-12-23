-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.

-- core/avatars.lua — Avatar fetch + disk-cache + decode + scale helper for
-- review authors (ui/detail.lua). Mirrors core/covers.lua's approach but
-- keyed by avatar URL (shared across novels/reviews) rather than by
-- (source_id, novel_path).
local DB   = require("core.db")
local Http = require("core.http")

local Avatars = {}

-- Un avatar d'avis s'affiche en ~48 px : au-delà de 256 Ko c'est une photo
-- brute (jusqu'à 3 Mo, ou un GIF animé de 200 images) dont le décodage figeait
-- l'onglet Avis. Ces fichiers sont refusés au téléchargement ET à la lecture.
local MAX_AVATAR_BYTES = 96 * 1024
local _failed = {}   -- url → true : échec déjà constaté pendant cette session
local _pruned = false

-- Recadre bb (déjà mis à l'échelle pour que son plus petit côté fasse
-- exactement size) en un carré size×size centré, puis découpe un cercle
-- inscrit dedans (coins passés en blanc) — pour une pdp ronde plutôt que le
-- carré brut décodé depuis le site. Protégé par pcall côté appelant : en cas
-- de souci avec une API blitbuffer inattendue, on préfère l'avatar carré
-- d'origine à un plantage de l'onglet Avis.
local function mask_circle(bb, size)
    local Blitbuffer = require("ffi/blitbuffer")
    local w, h = bb:getWidth(), bb:getHeight()
    local off_x = math.max(0, math.floor((w - size) / 2))
    local off_y = math.max(0, math.floor((h - size) / 2))

    local square = Blitbuffer.new(size, size)
    square:fill(Blitbuffer.COLOR_WHITE)
    square:blitFrom(bb, 0, 0, off_x, off_y, size, size)

    local r  = size / 2
    local r2 = r * r
    for y = 0, size - 1 do
        local dy = (y - r) + 0.5
        local dy2 = dy * dy
        for x = 0, size - 1 do
            local dx = (x - r) + 0.5
            if dx * dx + dy2 > r2 then
                square:setPixel(x, y, Blitbuffer.COLOR_WHITE)
            end
        end
    end
    -- bb (le carré mis à l'échelle non recadré) n'est libéré qu'une fois le
    -- masquage terminé sans erreur : si le pcall appelant échoue en cours de
    -- route, bb reste valide pour le repli sur l'avatar carré d'origine.
    bb:free()
    return square
end

local function try_render(data, size)
    local ok_ri, RenderImage = pcall(require, "ui/renderimage")
    if not ok_ri or not data or #data < 64 then return nil end
    local ok_bb, native = pcall(RenderImage.renderImageData, RenderImage, data, #data, false)
    if not ok_bb or not native then return nil end
    local nw, nh = native:getWidth(), native:getHeight()
    if nw <= 0 or nh <= 0 then native:free(); return nil end
    local scale = math.max(size / nw, size / nh)
    local dw = math.max(size, math.ceil(nw * scale))
    local dh = math.max(size, math.ceil(nh * scale))
    local scaled = native:scale(dw, dh)
    native:free()

    local ok_mask, rounded = pcall(mask_circle, scaled, size)
    if ok_mask and rounded then return rounded end
    return scaled
end

-- Disk cache only (no network) — safe to call synchronously while building
-- review rows. Returns nil if not cached yet (caller falls back to
-- initials).
function Avatars.getCached(url, size)
    if not url or url == "" then return nil end
    local data = DB.loadAvatarCache(url)
    if data and #data > MAX_AVATAR_BYTES then return nil end
    return try_render(data, size)
end

-- Downloads + disk-caches the raw bytes for a batch of URLs that aren't
-- already cached. Meant to be called once per page of reviews fetched, from
-- inside NetworkMgr:runWhenConnected (same place chapters/covers already do
-- their networking) — never from row rendering. Sequential and blocking,
-- like the rest of this codebase's network calls; fine for ~10 small
-- avatars per page, but it is extra latency added to every "Actualiser".
function Avatars.prefetch(urls)
    if not _pruned then
        _pruned = true
        pcall(DB.pruneAvatars, 150, MAX_AVATAR_BYTES)
    end
    local seen, todo = {}, {}
    for _, url in ipairs(urls) do
        if url and url ~= "" and not seen[url] and not _failed[url]
           and not DB.loadAvatarCache(url) then
            seen[url] = true
            todo[#todo + 1] = url
        end
    end
    if #todo == 0 then return end

    -- Tous les avatars en même temps (sous-processus) : ~1 latence réseau au lieu de N.
    local Parallel = require("core.parallel")
    if Parallel.available() then
        local jobs = {}
        for _, url in ipairs(todo) do
            jobs[#jobs + 1] = function()
                local data = Http.get(url, nil, 8, MAX_AVATAR_BYTES)
                if data and #data >= 64 then DB.saveAvatarCache(url, data) end
            end
        end
        if Parallel.runAndWait(jobs, 20) then
            for _, url in ipairs(todo) do
                if not DB.loadAvatarCache(url) then _failed[url] = true end
            end
            return
        end
    end

    for _, url in ipairs(todo) do
        local data = Http.get(url, nil, 8, MAX_AVATAR_BYTES)
        if data and #data >= 64 then
            DB.saveAvatarCache(url, data)
        else
            _failed[url] = true
        end
    end
end

-- ── Images jointes aux commentaires (GIF, images) ───────────────────────────
-- Un commentaire peut porter des pièces jointes (c.images = { {url, kind}, … }).
-- On n'affiche que la PREMIÈRE image d'un GIF (liseuse e-ink), à l'échelle de
-- la zone disponible. Fichiers > 400 Ko refusés (un GIF animé lourd figeait
-- le décodage, cf. MAX_AVATAR_BYTES).
local MAX_IMAGE_BYTES = 500 * 1024
local _img_failed = {}
local _img_bb, _img_order = {}, {}   -- images décodées gardées en mémoire (jamais libérées : partagées)
local _img_pruned = false

local function render_fit(data, max_w, max_h, upscale)
    local ok_ri, RenderImage = pcall(require, "ui/renderimage")
    if not ok_ri or not data or #data < 64 then return nil end
    local ok_bb, native = pcall(RenderImage.renderImageData, RenderImage, data, #data, false)
    if not ok_bb or not native then return nil end
    local nw, nh = native:getWidth(), native:getHeight()
    if nw <= 0 or nh <= 0 then native:free(); return nil end
    local scale = math.min(max_w / nw, max_h / nh)
    if upscale then scale = math.min(scale, 3) else scale = math.min(scale, 1) end   -- agrandit jusqu'à x3 au plus
    if scale == 1 then return native end
    local dw, dh = math.max(1, math.floor(nw * scale)), math.max(1, math.floor(nh * scale))
    local scaled = native:scale(dw, dh)
    native:free()
    return scaled
end

-- Cache disque seulement (jamais de réseau) : sûr pendant la construction des lignes.
function Avatars.getImage(url, max_w, max_h, upscale)
    if not url or url == "" or _img_failed[url] then return nil end
    local key = url .. "|" .. tostring(max_w) .. "x" .. tostring(max_h) .. (upscale and "|up" or "")
    if _img_bb[key] then return _img_bb[key] end
    local data = DB.loadImageCache(url)
    if not data or #data > MAX_IMAGE_BYTES then return nil end
    local ok, bb = pcall(render_fit, data, max_w, max_h, upscale)
    if not ok or not bb then _img_failed[url] = true; return nil end
    _img_bb[key] = bb
    _img_order[#_img_order + 1] = key
    if #_img_order > 24 then   -- garde 24 images décodées au plus (la plus ancienne est oubliée, pas libérée : peut encore être affichée)
        _img_bb[table.remove(_img_order, 1)] = nil
    end
    return bb
end

-- Télécharge (en parallèle si possible) les images pas encore en cache.
-- items : URLs (texte) ou { primary = image pleine taille, fallback = miniature }.
-- On essaie d'abord l'image pleine taille (bien plus nette une fois agrandie) ; si elle
-- est trop lourde ou échoue, on prend la miniature.
local _img_tried = {}

local function split_item(it)
    if type(it) == "string" then return it, nil end
    if type(it) == "table" and it.primary then return it.primary, it.fallback end
    return nil
end

local function fetch_item(primary, fallback)
    local data = Http.get(primary, nil, 10, MAX_IMAGE_BYTES)
    if data and #data >= 64 then DB.saveImageCache(primary, data); return true end
    if fallback and fallback ~= primary then
        data = Http.get(fallback, nil, 10, MAX_IMAGE_BYTES)
        if data and #data >= 64 then DB.saveImageCache(fallback, data); return true end
    end
    return false
end

function Avatars.prefetchImages(items)
    if type(items) ~= "table" then return end
    if not _img_pruned then
        _img_pruned = true
        pcall(DB.pruneImages, 60)
    end
    local seen, todo = {}, {}
    for _, it in ipairs(items) do
        local primary, fallback = split_item(it)
        if primary and primary ~= "" and not seen[primary] and not _img_tried[primary]
            and not DB.loadImageCache(primary) then
            seen[primary] = true
            todo[#todo + 1] = { primary, fallback }
            if #todo >= 12 then break end   -- au plus 12 images par lot
        end
    end
    if #todo == 0 then return end
    for _, t in ipairs(todo) do _img_tried[t[1]] = true end   -- un seul essai par session
    local Parallel = require("core.parallel")
    if Parallel.available() then
        local jobs = {}
        for _, t in ipairs(todo) do
            jobs[#jobs + 1] = function() fetch_item(t[1], t[2]) end
        end
        if Parallel.runAndWait(jobs, 25) then return end
    end
    for _, t in ipairs(todo) do fetch_item(t[1], t[2]) end
end

-- Pour les commentaires lus depuis le cache hors-ligne : ne télécharge que si le Wi-Fi est
-- déjà connecté (jamais de blocage en lecture hors-ligne).
function Avatars.prefetchImagesIfOnline(items)
    local ok, NM = pcall(require, "ui/network/manager")
    if ok and NM and NM.isConnected and NM:isConnected() then
        pcall(Avatars.prefetchImages, items)
    end
end

-- Images d'une liste de commentaires/avis (réponses imbriquées comprises) :
-- { primary = pleine taille, fallback = miniature } par image.
function Avatars.imageUrls(list)
    local out = {}
    local function walk(items)
        if type(items) ~= "table" then return end
        for _, c in ipairs(items) do
            if type(c.images) == "table" then
                for n, im in ipairs(c.images) do
                    if n > 2 then break end
                    if type(im) == "table" and im.url and im.url ~= "" then
                        out[#out + 1] = { primary = im.full or im.url, fallback = im.url }
                    end
                end
            end
            if c.replies then walk(c.replies) end
        end
    end
    walk(list)
    return out
end

return Avatars
