-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.
local T = require("core.i18n").T

local logger      = require("logger")
local ExtMgr = {}

-- Dossier du plugin (…/sefirah.koplugin) : les sources « maison » y sont livrées
-- dans extensions/, donc une simple installation du plugin suffit.
local _core_dir   = (debug.getinfo(1, "S").source or ""):match("^@?(.+)/[^/]+%.lua$") or ""
local _plugin_dir = _core_dir:match("^(.+)/[^/]+$") or _core_dir

-- Sources actives : sites "maison" (chacun un fichier .lua dans
-- extensions/, chargé via dofile à la demande).
--
-- WebNovel retirée : WebNovel.com est protégé par un challenge Cloudflare
-- (JS) que des requêtes HTTP brutes en Lua ne peuvent pas résoudre — pas de
-- contournement possible sans moteur JS embarqué, qui n'existe pas dans
-- KOReader. AO3 est de retour (extensions/ao3.lua, avec filtres).
-- Aucune source n'est livrée avec le plugin : elles se téléchargent depuis Sefirah Source Hub
-- (onglet Sources › « Actualiser le catalogue », Wi-Fi requis) et sont posées dans extensions/.
-- Chaque fichier déposé est détecté automatiquement (voir plus bas) : id, nom, site, langue et
-- version sont lus dans la source elle-même.
local metas = {}

local loaded = {}

-- Extensions MIXTES (mangas + romans dans le même site, type = "mixed") : le fichier expose deux sources
-- filles (x.parts), chacune de son propre type. Elles ne sont jamais listées (ni dans Sources ni dans
-- Parcourir) : Parcourir ouvre chaque titre avec l'id de sa fille, si bien que le lecteur d'images, le
-- lecteur de texte, la Bibliothèque et les téléchargements n'ont rien de particulier à gérer.
local children, childmeta = {}, {}
local function register_children(pid, x)
    if type(x) ~= "table" or x.type ~= "mixed" or type(x.parts) ~= "table" then return end
    for _, p in ipairs(x.parts) do
        if type(p) == "table" and type(p.id) == "string" and p.id ~= pid then
            children[p.id] = p
            childmeta[p.id] = {
                id = p.id, name = p.name or x.name or pid, site = p.site or x.site,
                lang = p.lang or x.lang or "en", version = p.version or x.version or "0.0.0",
                runtime = "lua", type = p.type, parent = pid,
            }
        end
    end
end

-- Sources du catalogue en ligne (Sefirah Source Hub) pas encore téléchargées : voir core/catalog.lua.
local remote = {}
function ExtMgr.setRemote(list) remote = type(list) == "table" and list or {} end

-- Adresse enregistrée par l'utilisateur pour Anime-Sama (réglages de la source).
do
    local ok, Settings = pcall(require, "sefirah_settings")
    if ok and Settings then
        local ok2, h = pcall(function() return Settings:getExt("animesama", "host", nil) end)
        if ok2 and type(h) == "string" and h ~= "" then
            for _, m in ipairs(metas) do
                if m.id == "animesama" then m.site = "https://" .. h end
            end
        end
    end
end

function ExtMgr.refreshSite(id, site)
    for _, m in ipairs(metas) do if m.id == id then m.site = site end end
    for cid, cm in pairs(childmeta) do
        if cm.parent == id then cm.site = site; if children[cid] then children[cid].site = site end end
    end
end

local function loadone(id)
    if loaded[id] then return loaded[id] end
    if children[id] then return children[id] end   -- source fille d'une extension mixte : pas de fichier à elle

    -- Extension livrée avec le plugin (extensions/<id>.lua).
    local ok, x = pcall(dofile, _plugin_dir .. "/extensions/" .. id .. ".lua")
    if ok and type(x) == "table" then
        loaded[id] = x
        register_children(id, x)
        return x
    end
    logger.err("Sefirah: impossible de charger l'extension", id, tostring(x))
    return nil
end

-- Chargement paresseux : chaque extension n'est compilée qu'à sa première
-- utilisation (ExtMgr.get), plus toutes d'un coup à l'ouverture de Sefirah.
function ExtMgr.init() end

local ok_lfs, lfs = pcall(require, "libs/libkoreader-lfs")
if not ok_lfs then lfs = require("lfs") end

-- Extensions « déposées » : tout fichier extensions/<id>.lua qui n'est pas dans la
-- table metas ci-dessus est détecté automatiquement, sans modifier ce fichier.
-- Ses infos (id, name, site, lang, version, type, listMode, richList) sont lues dans
-- l'extension elle-même ; l'icône est resources/sources/<id>.png.
-- Seuls les fichiers inconnus sont chargés ici (les autres restent en chargement paresseux).
do
    local known = {}
    for _, m in ipairs(metas) do known[m.id] = true end
    local names = {}
    local okd, iter, state, init = pcall(lfs.dir, _plugin_dir .. "/extensions")
    if okd then
        for f in iter, state, init do
            local id = f:match("^([%w_%-]+)%.lua$")
            if id and not known[id] then names[#names + 1] = id end
        end
    end
    table.sort(names)
    for _, id in ipairs(names) do
        local ok, x = pcall(dofile, _plugin_dir .. "/extensions/" .. id .. ".lua")
        if ok and type(x) == "table" and x.id == id then
            loaded[id] = x
            register_children(id, x)
            metas[#metas + 1] = {
                id = id, name = x.name or id, site = x.site, lang = x.lang or "en",
                version = x.version or "0.0.0", runtime = "lua",
                type = x.type, listMode = x.listMode, richList = x.richList,
            }
        else
            logger.warn("Sefirah: extension ignorée (id différent du nom de fichier ou erreur)", id, ok and "" or tostring(x))
        end
    end
end

-- Ajout à chaud d'une source reçue (sans redémarrer KOReader).
function ExtMgr.addFile(id)
    if not id:match("^[%w_%-]+$") then return false, "id" end
    loaded[id] = nil
    local ok, x = pcall(dofile, _plugin_dir .. "/extensions/" .. id .. ".lua")
    if not (ok and type(x) == "table" and x.id == id) then
        return false, ok and "id différent du nom de fichier" or tostring(x)
    end
    loaded[id] = x
    register_children(id, x)
    local meta
    for _, m in ipairs(metas) do if m.id == id then meta = m end end
    if not meta then meta = { id = id }; metas[#metas + 1] = meta end
    meta.name = x.name or id; meta.site = x.site; meta.lang = x.lang or "en"
    meta.version = x.version or "0.0.0"; meta.runtime = "lua"
    meta.type = x.type; meta.listMode = x.listMode; meta.richList = x.richList
    return true
end

-- Une source est disponible si son fichier existe — sans charger le fichier.
local function available(id)
    return lfs.attributes(_plugin_dir .. "/extensions/" .. id .. ".lua", "mode") == "file"
end

function ExtMgr.get(id)
    return loadone(id)
end

-- Le catalogue gardé dans les réglages (hub_cache) n'était lu que par l'onglet Sources : tant qu'on
-- ne l'avait pas ouvert, une source dont le fichier a disparu (mise à jour du plugin) était inconnue
-- et tout passait pour un roman. On le lit donc ici, une seule fois, sans toucher au réseau.
local _remote_tried = false
function ExtMgr.getMeta(id)
    if childmeta[id] then return childmeta[id] end
    for _, m in ipairs(metas) do
        if m.id == id then return m end
    end
    if not _remote_tried and #remote == 0 then
        _remote_tried = true
        pcall(function() require("core.catalog").entries() end)
    end
    for _, m in ipairs(remote) do
        if m.id == id then return m end
    end
    return nil
end

-- Toutes les sources livrées avec le plugin (installées ou non).
function ExtMgr.available()
    local r = {}
    for _, m in ipairs(metas) do
        if available(m.id) then
            local x = {}
            for k, v in pairs(m) do x[k] = v end
            r[#r + 1] = x
        end
    end
    table.sort(r, function(a, b)
        return tostring(a.name or a.id):lower() < tostring(b.name or b.id):lower()
    end)
    return r
end

-- Sources livrées + sources du catalogue en ligne pas encore sur la liseuse (marquées remote = true).
local function with_remote()
    local r, have = ExtMgr.available(), {}
    for _, m in ipairs(r) do have[m.id] = true end
    for _, m in ipairs(remote) do
        if not have[m.id] and not available(m.id) then
            local x = {}
            for k, v in pairs(m) do x[k] = v end
            r[#r + 1] = x
        end
    end
    table.sort(r, function(a, b)
        return tostring(a.name or a.id):lower() < tostring(b.name or b.id):lower()
    end)
    return r
end

-- Une source doit être installée explicitement (onglet Sources) avant
-- d'apparaître dans Parcourir et d'être utilisée par la recherche globale.
local function installed_set()
    local set = {}
    local list = require("sefirah_settings"):get("installed_sources")
    if type(list) == "table" then
        for _, id in ipairs(list) do set[id] = true end
    end
    return set
end

-- Installée = cochée dans les réglages ET fichier présent : si le .lua a été supprimé, la source
-- n'est plus « installée » (plus d'engrenage fantôme), elle redevient téléchargeable depuis le Hub.
function ExtMgr.isInstalled(id)
    if childmeta[id] then return ExtMgr.isInstalled(childmeta[id].parent) end   -- source fille : suit son extension
    return installed_set()[id] == true and available(id)
end

function ExtMgr.installed()
    local set, r = installed_set(), {}
    for _, m in ipairs(ExtMgr.available()) do
        if set[m.id] then r[#r + 1] = m end
    end
    table.sort(r, function(a, b)
        return tostring(a.name or a.id):lower() < tostring(b.name or b.id):lower()
    end)
    return r
end

-- ── Langues ───────────────────────────────────────────────────────────────────
local LANG_LABELS = {
    fr = T("Français"), en = T("Anglais"), es = T("Espagnol"), zh = T("Chinois"),
    pt = T("Portugais"), de = T("Allemand"), it = T("Italien"), ja = T("Japonais"),
    ko = T("Coréen"), multi = T("Multilingue"), ru = T("Russe"), id = T("Indonésien"), tr = T("Turc"), ar = T("Arabe"), vi = T("Vietnamien"),
}

function ExtMgr.langCode(m)
    return ((m.lang or "en"):lower():match("^(%a+)")) or "en"
end

function ExtMgr.langLabel(code)
    return LANG_LABELS[code] or code:upper()
end

-- Langues présentes parmi les sources disponibles : { {code=, label=, count=}, ... }
-- « Multilingue » (code « multi ») est une catégorie à part entière : ces sources
-- ne s'affichent plus dans chaque langue, seulement quand « Multilingue » est coché.
-- Elle est placée en dernier dans la liste.
function ExtMgr.languages(all_sources)
    local counts, list = {}, {}
    for _, m in ipairs(all_sources and with_remote() or ExtMgr.installed()) do
        local c = ExtMgr.langCode(m)
        if not counts[c] then
            counts[c] = { code = c, label = ExtMgr.langLabel(c), count = 0 }
            list[#list + 1] = counts[c]
        end
        counts[c].count = counts[c].count + 1
    end
    table.sort(list, function(a, b)
        if (a.code == "multi") ~= (b.code == "multi") then return b.code == "multi" end
        return a.label < b.label
    end)
    return list
end

-- Codes de langue actuellement retenus par le filtre (ordre d'affichage),
-- limités aux langues qui existent encore. Liste vide = pas de filtre.
function ExtMgr.activeLangCodes(all_sources)
    local sel = require("sefirah_settings"):get("lang_filter")
    if type(sel) ~= "table" or #sel == 0 then return {} end
    local wanted = {}
    for _, c in ipairs(sel) do wanted[c] = true end
    local r = {}
    for _, l in ipairs(ExtMgr.languages(all_sources)) do
        if wanted[l.code] then r[#r + 1] = l.code end
    end
    return r
end

local function filter_by_lang(all, all_sources)
    local codes = ExtMgr.activeLangCodes(all_sources)
    if #codes == 0 then return all end
    local set = {}
    for _, c in ipairs(codes) do set[c] = true end
    local r = {}
    for _, m in ipairs(all) do
        local c = ExtMgr.langCode(m)
        if set[c] then r[#r + 1] = m end
    end
    return r
end

-- ── Type de contenu : « novels » ou « manga » (bascule Novels | Mangas en haut) ──
function ExtMgr.kindOf(id)
    local m = ExtMgr.getMeta(id)
    if m and m.type == "manga" then return "manga" end
    if m and m.type == "mixed" then return "mixed" end
    return "novels"
end

-- with_mixed : seuls Parcourir et Sources ont la 3e colonne « Mixtes » ; partout ailleurs (Bibliothèque…)
-- « mixed » se ramène à « novels » (sans modifier le réglage mémorisé).
function ExtMgr.currentKind(with_mixed)
    local k = require("sefirah_settings"):get("content_kind")
    if k == "manga" then return "manga" end
    if k == "mixed" and with_mixed then return "mixed" end
    return "novels"
end

function ExtMgr.setKind(k)
    require("sefirah_settings"):set("content_kind", (k == "manga" or k == "mixed") and k or "novels")
end

local function filter_by_kind(all)
    local k, r = ExtMgr.currentKind(true), {}
    for _, m in ipairs(all) do
        if ExtMgr.kindOf(m.id) == k then r[#r + 1] = m end
    end
    return r
end

-- Nombre de sources par type { novels = n, manga = n } (filtre de langue appliqué),
-- parmi les sources installées ou, avec all_sources, toutes les sources disponibles.
function ExtMgr.kindCounts(all_sources)
    local c = { novels = 0, manga = 0, mixed = 0 }
    for _, m in ipairs(filter_by_lang(all_sources and with_remote() or ExtMgr.installed(), all_sources)) do
        local k = ExtMgr.kindOf(m.id)
        c[k] = c[k] + 1
    end
    return c
end

-- Sources INSTALLÉES, filtrées par langue et par type (utilisé par Parcourir).
function ExtMgr.visible()
    return filter_by_kind(filter_by_lang(ExtMgr.installed()))
end

-- Toutes les sources disponibles, filtrées par langue (onglet Sources).
function ExtMgr.visibleAll()
    return filter_by_kind(filter_by_lang(with_remote(), true))
end

-- Suffixe de titre « · FR/EN » quand un filtre est actif, sinon "".
function ExtMgr.langTitleSuffix(all_sources)
    local codes = ExtMgr.activeLangCodes(all_sources)
    if #codes == 0 then return "" end
    local up = {}
    for i, c in ipairs(codes) do up[i] = c:upper() end
    return "  ·  " .. table.concat(up, "/")
end

function ExtMgr.install(id)
    if not ExtMgr.getMeta(id) or not available(id) then
        return false, T("Source introuvable")
    end
    if ExtMgr.isInstalled(id) then return true end
    local Settings = require("sefirah_settings")
    local list = {}
    for _, v in ipairs(Settings:get("installed_sources") or {}) do list[#list + 1] = v end
    list[#list + 1] = id
    Settings:set("installed_sources", list)
    return true
end

-- Suppression réelle : efface le fichier de la source (elle reste re-téléchargeable depuis le Hub),
-- la retire de la liste des sources installées et oublie sa version Hub.
function ExtMgr.removeFile(id)
    if not tostring(id):match("^[%w_%-]+$") then return false end
    ExtMgr.uninstall(id)
    loaded[id] = nil
    local path = _plugin_dir .. "/extensions/" .. id .. ".lua"
    if lfs.attributes(path, "mode") == "file" then
        os.remove(path .. ".bak")
        if not os.remove(path) then return false end
    end
    local Settings = require("sefirah_settings")
    local v = {}
    for k, x in pairs(Settings:get("hub_versions") or {}) do if k ~= id then v[k] = x end end
    Settings:set("hub_versions", v)
    return true
end

function ExtMgr.uninstall(id)
    local Settings = require("sefirah_settings")
    local list = {}
    for _, v in ipairs(Settings:get("installed_sources") or {}) do
        if v ~= id then list[#list + 1] = v end
    end
    Settings:set("installed_sources", list)
    return true
end

return ExtMgr
