-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.

-- core/madara.lua — moteur générique pour les sites au thème WordPress « Madara ».
-- Une extension = un petit fichier extensions/<id>.lua qui appelle  require("core.madara").new{ … }.
-- Tout le reste (liste, recherche, fiche, chapitres, pages, adresse modifiable) est ici, une seule fois.
--
-- Adapté du moteur « madara » du plugin LectorIncho (MIT, © 2026 paranormalm), lui-même porté de
-- lib-multisrc/madara de Keiyoushi (Apache-2.0). Voir THIRD_PARTY_NOTICES.md.
--
-- Fonctionnement du thème :
--   liste / recherche : /page/N/?s=…&post_type=wp-manga&m_orderby=…  (ou l'archive /<sub>/page/N/ si archive=true)
--   fiche             : /<sub>/<slug>/
--   chapitres         : POST /<sub>/<slug>/ajax/chapters/  (repli : liste dans la fiche), plus récent d'abord
--   pages             : <img class="wp-manga-chapter-img"> (data-src ou src)
--
-- Options (cfg) :
--   id, name, host                (obligatoires : id = nom du fichier)
--   lang      "es"                langue de la source
--   version   "0.1.0"
--   sub       "manga"             dossier des fiches quand ce n'est pas « manga » (marmota : « comic »…)
--   archive   true                liste prise sur l'archive /<sub>/ au lieu de la page de recherche
--                                 (sites à l'apparence personnalisée)
--   ua                            User-Agent
--   novelSub  "novelas"           site MIXTE (mangas + romans) : dossier des fiches de romans. L'extension
--                                 devient de type « mixte » et expose deux sources filles
--                                 (<id>-manga, <id>-novel) : voir core/extmgr.lua.
--   catalog   true                liste/recherche par les pages de catalogue d'Inmortal Scan
--                                 (/<sub>/?catalog_page=N&catalog_order=…&catalog_search=…)
--   advanced  true                filtres de la « recherche avancée » Madara dans Parcourir et en recherche :
--                                 genres (multi) + condition OU/ET, statut (multi), contenu adulte, année.
--                                 Sans effet avec catalog / archive.
--   genres    { {"slug","Nom"} }  genres proposés (les cases à cocher de la recherche avancée du site)
--
-- Non testé sur liseuse ni contre les vrais sites : écrit d'après le code de LectorIncho.

local logger = require("logger")
local T = require("core.i18n").T
local M = {}

-- ───────────────────────── utilitaires texte / HTML ─────────────────────────
local function cp2utf8(c)
    if not c or c <= 0 or c > 0x10FFFF then return nil end
    if c < 0x80 then return string.char(c) end
    if c < 0x800 then return string.char(0xC0 + math.floor(c / 64), 0x80 + c % 64) end
    if c < 0x10000 then
        return string.char(0xE0 + math.floor(c / 4096), 0x80 + math.floor(c / 64) % 64, 0x80 + c % 64)
    end
    return string.char(0xF0 + math.floor(c / 262144), 0x80 + math.floor(c / 4096) % 64,
        0x80 + math.floor(c / 64) % 64, 0x80 + c % 64)
end
local ENT = { amp = "&", lt = "<", gt = ">", quot = '"', apos = "'", nbsp = " ",
    rsquo = "’", lsquo = "‘", ldquo = "“", rdquo = "”", hellip = "…", ndash = "–", mdash = "—",
    laquo = "«", raquo = "»", iexcl = "¡", iquest = "¿",
    aacute = "á", eacute = "é", iacute = "í", oacute = "ó", uacute = "ú", ntilde = "ñ", uuml = "ü",
    Aacute = "Á", Eacute = "É", Iacute = "Í", Oacute = "Ó", Uacute = "Ú", Ntilde = "Ñ" }
local function dec(s)
    if not s then return s end
    return (s:gsub("&(#?%w+);", function(e)
        local n = e:match("^#[xX](%x+)$")
        if n then return cp2utf8(tonumber(n, 16)) end
        n = e:match("^#(%d+)$")
        if n then return cp2utf8(tonumber(n)) end
        return ENT[e]
    end))
end
local function trim(s) return ((s or ""):match("^%s*(.-)%s*$")) end
local function clean(h)
    h = (h or ""):gsub("<[^>]*>", " ")
    h = dec(h):gsub("\194\160", " "):gsub("%s+", " ")
    return trim(h)
end
local NL = string.char(10)
local function para(h)
    h = (h or ""):gsub("<script.-</script>", ""):gsub("<style.-</style>", "")
    h = h:gsub("</p>", NL .. NL):gsub("<br%s*/?>", NL):gsub("<[^>]+>", "")
    h = dec(h):gsub(string.char(13), ""):gsub("\194\160", " "):gsub(" +", " ")
    h = h:gsub(" *" .. NL .. " *", NL):gsub(NL .. NL .. "+", NL .. NL)
    return trim(h)
end
local function attr(tag, n)
    if not tag then return nil end
    local k = "%f[%w_%-]" .. n:gsub("%-", "%%-") .. "%s*=%s*"
    local v = tag:match(k .. '"([^"]*)"') or tag:match(k .. "'([^']*)'")
    return v and trim(dec(v))
end
local function enc(s)
    return (tostring(s):gsub("([^%w%-%._~])", function(c) return string.format("%%%02X", c:byte()) end))
end
-- Espaces et lettres non ASCII d'une adresse d'image : à échapper pour la requête.
local function escape_url(u)
    return (u:gsub("[%s\128-\255]", function(c) return string.format("%%%02X", c:byte()) end))
end

-- Adresse d'image d'une balise <img> (attributs « paresseux » d'abord ; ignore les pastilles inline).
local function img_src(tag)
    if not tag then return nil end
    for _, name in ipairs({ "data-src", "data-lazy-src", "data-original", "src" }) do
        local v = attr(tag, name)
        if v and v ~= "" and not v:match("^data:") then return v end
    end
end

local BLOCK_MAX = 6000 -- une carte de liste n'est jamais plus longue (évite d'avaler la barre latérale)

-- Contenu de chaque <div> dont la liste de classes contient `word`, coupé au suivant (et à BLOCK_MAX).
local function blocks(html, word, tag)
    tag = tag or "div"
    local starts = {}
    for at, class in html:gmatch("()<" .. tag .. '%s+class="([^"]*)"') do
        if (" " .. class .. " "):find(" " .. word .. " ", 1, true) then starts[#starts + 1] = at end
    end
    local out = {}
    for i, at in ipairs(starts) do
        local to = math.min((starts[i + 1] or #html + 1) - 1, at + BLOCK_MAX)
        out[i] = html:sub(at, to)
    end
    return out
end

-- Contenu du premier <div> dont la liste de classes contient `word`, en comptant les <div> imbriqués.
local function div_content(html, word)
    local from
    for class, after in html:gmatch('<div%s+class="([^"]*)"[^>]*>()') do
        if (" " .. class .. " "):find(" " .. word .. " ", 1, true) then from = after; break end
    end
    if not from then return nil end
    local depth = 1
    for start, slash in html:gmatch("()<(/?)div%f[^%w]") do
        if start >= from then
            depth = depth + (slash == "/" and -1 or 1)
            if depth == 0 then return html:sub(from, start - 1) end
        end
    end
    return html:sub(from)
end

local function meta_prop(html, prop)
    for tag in html:gmatch("<meta%s[^>]*>") do
        if attr(tag, "property") == prop or attr(tag, "name") == prop then return attr(tag, "content") end
    end
end

-- ───────────────────────── moteur ─────────────────────────
function M.new(cfg)
    local ID = assert(cfg.id, "madara: id manquant")
    local DEFAULT_HOST = assert(cfg.host, "madara: host manquant")
    local NAME = cfg.name or ID
    local SUB = cfg.sub or "manga"
    local ARCHIVE = cfg.archive and true or false
    local UA = cfg.ua or "Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Mobile Safari/537.36"
    local NOVEL_SUB = cfg.novelSub
    local MIXED = NOVEL_SUB ~= nil
    local CATALOG = cfg.catalog and true or false
    -- theme_search : thème avec ses propres filtres « ?genre=…&status=… » (un seul choix chacun, ex. Taurus).
    local ADV = (cfg.advanced or cfg.theme_search) and not cfg.catalog and not cfg.archive and true or false
    local REVIEWS = cfg.reviews and true or false   -- avis = commentaires du plugin « Disqus-like comments » (dlc-*, ex. Inmortal Scan) ou, à défaut, commentaires WordPress standard (ex. Inventario Oculto)
    local LANG = cfg.lang or "es"
    local VERSION = cfg.version or "0.1.0"
    local SUBS = { { sub = SUB, kind = "manga" } }
    if MIXED then SUBS[2] = { sub = NOVEL_SUB, kind = "novel" } end
    local CHILD_ID = { manga = ID .. "-manga", novel = ID .. "-novel" }
    local PARTS = {}

    -- adresse (modifiable dans Sources ▸ ⚙) — comme core/mangathemesia.lua, mais « www. » est conservé
    -- (certains sites de ce thème ne répondent qu'avec).
    local function clean_host(h)
        h = tostring(h or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("^%a+://", ""):gsub("/.*$", "")
        if h:match("^[%w%-]+%.[%w%.%-]+$") then return h:lower() end
        return nil
    end
    local function saved_host()
        local ok, S = pcall(require, "sefirah_settings")
        if not ok or not S then return nil end
        local ok2, v = pcall(function() return S:getExt(ID, "host", nil) end)
        return ok2 and clean_host(v) or nil
    end
    local HOST = saved_host() or clean_host(DEFAULT_HOST)
    local BASE = "https://" .. HOST
    local ok_bp, Bypass = pcall(require, "core.dnsbypass")
    if ok_bp and Bypass then Bypass.register(HOST) else Bypass = nil end

    -- Pause entre deux requêtes vers le site (deux par seconde au plus).
    local last = 0
    local function wait()
        local ok, socket = pcall(require, "socket")
        if not ok then return end
        local now = socket.gettime()
        if now - last < 0.5 then socket.sleep(0.5 - (now - last)) end
        last = socket.gettime()
    end

    local function get(p)
        wait()
        local url = p:match("^https?://") and p or (BASE .. p)
        local body, code = require("core.net").get(url, {
            headers = { ["User-Agent"] = UA, ["Referer"] = BASE .. "/" }, timeout = 20 })
        if body and #body > 2 then return body end
        logger.warn(NAME .. ": échec", url, tostring(code))
        return nil, tostring(code)
    end

    -- core.net ne sait faire que des GET : le POST de la liste des chapitres est fait ici.
    local function post(p, referer)
        wait()
        local url = p:match("^https?://") and p or (BASE .. p)
        local ok, res = pcall(function()
            local ltn12 = require("ltn12")
            local req = url:match("^https") and require("ssl.https") or require("socket.http")
            local chunks, total = {}, 0
            local okr, code = req.request({
                url = url, method = "POST",
                source = ltn12.source.string(""),
                sink = function(chunk)
                    if chunk then
                        total = total + #chunk
                        if total > 4 * 1024 * 1024 then return nil, "too_large" end
                        chunks[#chunks + 1] = chunk
                    end
                    return 1
                end,
                headers = {
                    ["User-Agent"] = UA, ["Referer"] = referer or (BASE .. "/"),
                    ["X-Requested-With"] = "XMLHttpRequest",
                    ["Content-Type"] = "application/x-www-form-urlencoded", ["Content-Length"] = "0",
                },
                timeout = 20,
            })
            if okr and code == 200 then return table.concat(chunks) end
            return nil, tostring(code)
        end)
        if ok and res then return res end
        logger.warn(NAME .. ": POST échoué", url, tostring(ok and "" or res))
        return nil
    end

    local function abs(u)
        if not u or u == "" then return nil end
        if u:sub(1, 2) == "//" then return "https:" .. u end
        if u:sub(1, 1) == "/" then return BASE .. u end
        if not u:match("^https?://") then return BASE .. "/" .. u end
        return u
    end

    -- Chemin dans le site, sans l'adresse (une nouvelle adresse continue de marcher).
    local function site_path(href)
        href = dec(tostring(href or ""))
        return href:match("^https?://[^/]+(/.*)$") or (href:sub(1, 1) == "/" and href) or nil
    end

    -- « /<sub>/<slug>/ » (accepte aussi une adresse complète) → chemin, slug, type (« manga » | « novel »)
    local function manga_path(path)
        local p = site_path(path)
        if not p then return nil end
        for _, sd in ipairs(SUBS) do
            local slug = p:match("^/" .. sd.sub:gsub("%-", "%%-") .. "/([^/?#]+)")
            if slug and slug ~= "feed" and slug ~= "page" then
                return "/" .. sd.sub .. "/" .. slug .. "/", slug, sd.kind
            end
        end
    end

    -- Une carte de liste → { name, path, cover } (nil si elle n'a pas de lien de manga).
    local function card(b)
        local path, name, alt, cover, kind
        for tag, inner in b:gmatch("<a(%s[^>]*)>(.-)</a>") do
            local p, _, k = manga_path(attr(tag, "href"))
            if p and (not path or p == path) then
                path, kind = p, k
                local img = inner:match("<img%s[^>]*>")
                if img then
                    cover = cover or img_src(img)
                    local t = attr(tag, "title")
                    alt = alt or (t and t ~= "" and t) or nil
                    alt = alt or ((attr(img, "alt") or "") ~= "" and attr(img, "alt")) or nil
                elseif not name then
                    local text = clean(inner)
                    name = text ~= "" and text or nil
                end
            end
        end
        name = name or alt
        cover = cover or img_src(b:match("<img%s[^>]*>"))
        if path and name and name ~= "" then
            local item = { name = name, path = path, cover = cover and escape_url(abs(cover)) or nil }
            if MIXED then item.kind = kind; item.source_id = CHILD_ID[kind] end   -- Parcourir ouvre la fiche avec la source fille
            return item
        end
    end

    local function parse_list(html)
        local parts = blocks(html, "scanim-catalog-card", "article")   -- catalogue d'Inmortal Scan
        if #parts == 0 then
            for _, word in ipairs({ "c-tabs-item__content", "manga__item", "page-item-detail" }) do
                parts = blocks(html, word)
                if #parts > 0 then break end
            end
        end
        if #parts == 0 then -- apparence personnalisée : liens qui entourent une couverture
            for a in html:gmatch("<a%s[^>]*>.-</a>") do
                if a:find("wp-post-image", 1, true) then parts[#parts + 1] = a end
            end
        end
        local out, seen = {}, {}
        for _, b in ipairs(parts) do
            local item = card(b)
            if item and not seen[item.path] then
                seen[item.path] = true
                out[#out + 1] = item
            end
        end
        return out
    end

    -- ── filtres ──
    local function opts(list) local o = {} for _, p in ipairs(list) do o[#o + 1] = { id = p[1], label = p[2] } end return o end
    local ORDER_F
    if CATALOG then
        ORDER_F = { key = "order", label = T("Tri"), default = "updated", options = opts({
            { "updated", T("Dernière mise à jour") }, { "title", T("A → Z") }, { "rating", T("Mieux notés") } }) }
    else
        ORDER_F = { key = "order", label = T("Tri"), default = "views", options = opts({
            { "views", T("Plus lus") }, { "latest", T("Dernière mise à jour") }, { "trending", T("Tendances") },
            { "new-manga", T("Nouveautés") }, { "rating", T("Mieux notés") }, { "alphabet", T("A → Z") } }) }
    end
    if cfg.theme_search then
        table.insert(ORDER_F.options, { id = "chapters", label = T("Chapitres") })
    end
    local TYPE_F = { key = "type", label = T("Type"), default = "all", options = opts({
        { "all", T("Tous") }, { "manga", T("Mangas") }, { "novel", T("Romans") } }) }

    -- Filtres de la recherche avancée Madara (cfg.advanced) : /?s=&post_type=wp-manga&genre[]=…&op=1&status[]=…
    local ADV_FILTERS = {}
    if cfg.theme_search then
        local function single(key, label, list)
            local all = { { "all", T("Tous") } }
            for _, p in ipairs(list) do all[#all + 1] = p end
            return { key = key, label = label, default = "all", options = opts(all) }
        end
        ADV_FILTERS[1] = single("genre", T("Genres"), cfg.genres or {})
        ADV_FILTERS[2] = single("status", T("Statut"), {
            { "on-going", T("En cours") }, { "end", T("Terminé") }, { "canceled", T("Annulé") },
            { "on-hold", T("En pause") }, { "upcoming", T("À venir") } })
    elseif ADV then
        local function multi(key, label, list)
            return { key = key, label = label, default = "", multi = true, options = opts(list) }
        end
        if type(cfg.genres) == "table" and #cfg.genres > 0 then
            ADV_FILTERS[#ADV_FILTERS + 1] = multi("genre", T("Genres"), cfg.genres)
            ADV_FILTERS[#ADV_FILTERS + 1] = { key = "op", label = T("Condition des genres"), default = "or",
                options = opts({ { "or", T("Au moins un des genres") }, { "and", T("Tous les genres") } }) }
        end
        ADV_FILTERS[#ADV_FILTERS + 1] = multi("status", T("Statut"), {
            { "on-going", T("En cours") }, { "end", T("Terminé") }, { "canceled", T("Annulé") },
            { "on-hold", T("En pause") }, { "upcoming", T("À venir") } })
        ADV_FILTERS[#ADV_FILTERS + 1] = { key = "adult", label = T("Contenu adulte"), default = "all",
            options = opts({ { "all", T("Tous") }, { "0", T("Sans contenu adulte") }, { "1", T("Seulement adulte") } }) }
        local years, y0 = { { "all", T("Tous") } }, tonumber(os.date("%Y")) or 2026
        for y = y0, 2005, -1 do years[#years + 1] = { tostring(y), tostring(y) } end
        ADV_FILTERS[#ADV_FILTERS + 1] = { key = "release", label = T("Année de sortie"), default = "all", options = opts(years) }
    end
    local POPULAR_F = MIXED and { ORDER_F, TYPE_F } or { ORDER_F }
    for _, f in ipairs(ADV_FILTERS) do POPULAR_F[#POPULAR_F + 1] = f end

    local ext = { id = ID, name = NAME, site = BASE, lang = LANG, version = VERSION,
        type = MIXED and "mixed" or "manga", adultDeep = true, popularFilters = POPULAR_F,
        searchFilters = ADV and ADV_FILTERS or {}, hasReviews = REVIEWS, chapterCommentsPanel = false }

    -- Une requête de liste → liste d'éléments, ou nil + erreur. `only` : ne garde qu'un type (sites mixtes
    -- dont la page de recherche renvoie tout).
    local function fetch_items(path, only)
        local html, err = get(path)
        if not html then return nil, err end
        local items = parse_list(html)
        if only and MIXED then
            local keep = {}
            for _, it in ipairs(items) do if it.kind == only then keep[#keep + 1] = it end end
            items = keep
        end
        return items
    end

    -- Paramètres de la recherche avancée (genres, statut, adulte, année) → « &genre%5B%5D=…&op=1&… » (ou « »).
    local function adv_query(f)
        if not ADV or type(f) ~= "table" then return "" end
        local function val(k)
            local v = f[k]
            if v == nil or v == "" or v == "all" then return nil end
            return tostring(v)
        end
        if cfg.theme_search then
            local q = "&type=manga"
            if val("genre") then q = q .. "&genre=" .. enc(val("genre")) end
            if val("status") then q = q .. "&status=" .. enc(val("status")) end
            return q
        end
        local q = {}
        local g = val("genre")
        if g then
            for x in g:gmatch("[^,]+") do q[#q + 1] = "genre%5B%5D=" .. enc(x) end
            if #q > 0 and val("op") == "and" then q[#q + 1] = "op=1" end
        end
        local st = val("status")
        if st then for x in st:gmatch("[^,]+") do q[#q + 1] = "status%5B%5D=" .. enc(x) end end
        local a = val("adult")
        local okA, AdultF = pcall(require, "core.adult")
        if okA and AdultF.blocked() then a = "0" end   -- filtre +18 de Sefirah
        if a then q[#q + 1] = "adult=" .. enc(a) end
        local y = val("release"); if y then q[#q + 1] = "release=" .. enc(y) end
        return #q > 0 and ("&" .. table.concat(q, "&")) or ""
    end

    -- Adresses à interroger pour une page de liste (une par type quand le site a des catalogues séparés).
    local function list_requests(page, order, term, want, f)
        local reqs = {}
        if CATALOG then
            for _, sd in ipairs(SUBS) do
                if want == "all" or want == sd.kind then
                    local q = "?catalog_page=" .. page .. (term and ("&catalog_search=" .. enc(term)) or ("&catalog_order=" .. enc(order)))
                    reqs[#reqs + 1] = { path = "/" .. sd.sub .. "/" .. q }
                end
            end
        elseif term then
            reqs[1] = { path = "/page/" .. page .. "/?s=" .. enc(term) .. "&post_type=wp-manga" .. adv_query(f), only = (want ~= "all") and want or nil }
        elseif ARCHIVE then
            reqs[1] = { path = "/" .. SUB .. "/" .. (page > 1 and ("page/" .. page .. "/") or "") .. "?m_orderby=" .. enc(order) }
        else
            reqs[1] = { path = "/page/" .. page .. "/?s=&post_type=wp-manga&m_orderby=" .. enc(order) .. adv_query(f), only = (want ~= "all") and want or nil }
        end
        return reqs
    end

    local function run_list(page, order, term, want, what, f)
        local out, seen, failed, err = {}, {}, 0, nil
        local reqs = list_requests(page, order, term, want, f)
        for _, rq in ipairs(reqs) do
            local items, e = fetch_items(rq.path, rq.only)
            if items then
                for _, it in ipairs(items) do
                    if not seen[it.path] then seen[it.path] = true; out[#out + 1] = it end
                end
            else
                failed = failed + 1; err = e
            end
        end
        if failed == #reqs and #reqs > 0 and page == 1 then
            return { novels = {}, error = what .. tostring(err) .. ")" }
        end
        return { novels = out }   -- page suivante en échec ou vide = fin de la liste
    end

    function ext:popularNovels(page, options)
        page = tonumber(page) or 1
        local f = (options and options.filters) or {}
        local order = (f.order and f.order ~= "") and tostring(f.order) or ORDER_F.default
        local want = (MIXED and f.type and f.type ~= "") and tostring(f.type) or "all"
        return run_list(page, order, nil, want, T("Site injoignable ("), f)
    end

    function ext:searchNovels(term, page, options)
        term = trim(tostring(term or ""))
        if term == "" then return ext:popularNovels(page, options) end
        return run_list(tonumber(page) or 1, ORDER_F.default, term, "all", T("Recherche impossible ("),
            options and options.filters)
    end

    -- ── fiche ──
    -- Valeur d'une ligne « post-content_item » d'après son intitulé (Estado, Status, Autor…).
    local function field(html, ...)
        local wanted = { ... }
        for item in html:gmatch('<div class="post%-content_item[^"]*">(.-)</div>%s*</div>') do
            local heading = clean(item:match("<h5[^>]*>(.-)</h5>") or ""):lower()
            for _, want in ipairs(wanted) do
                if heading:find(want, 1, true) then
                    return clean(item:match('class="summary%-content[^"]*">(.*)$') or "")
                end
            end
        end
        return ""
    end

    -- Chapitres, du plus ancien au plus récent. Les chapitres payants (« premium-block ») ou
    -- programmés sont ignorés (compte dans `locked`).
    local function chapter_list(html, mpath)
        local list, seen, locked = {}, {}, 0
        for class, li in html:gmatch('<li%s+class="([^"]*wp%-manga%-chapter[^"]*)"[^>]*>(.-)</li>') do
            local href, name = li:match('<a%s[^>]-href%s*=%s*"([^"]*)"[^>]*>(.-)</a>')
            local p = href and href:match("^https?://") and site_path(href)
            -- Chapitres « avec pub » (badge « Ads », plugin Velnio) : illisibles sur liseuse, on les masque.
            local txt = li:gsub("<[^>]*>", " ")
            local ad = class:lower():find("velnio", 1, true) or li:lower():find("velnio", 1, true)
                or txt:find("%sAds%s*$") or txt:find("%sAds%s+%d") or li:find(">%s*Ads%s*<")
            if ad or class:find("premium-block", 1, true) or class:find("scheduled", 1, true) then
                locked = locked + 1
            elseif p and p:sub(1, #mpath) == mpath and #p > #mpath and not seen[p] then
                seen[p] = true
                list[#list + 1] = { name = clean(name), path = p }
            end
        end
        local out = {}
        for i = #list, 1, -1 do out[#out + 1] = list[i] end -- le site donne le plus récent d'abord
        return out, locked
    end

    local function load_manga(path)
        local mpath, slug = manga_path(path)
        if not mpath then return nil end
        local html = get(mpath)
        if not html then return nil end
        local title = html:match('<div class="post%-title">%s*<h1[^>]*>(.-)</h1>') or html:match("<h1[^>]*>(.-)</h1>")
        title = clean((title or ""):gsub("<span.-</span>", ""))
        if title == "" then title = trim(dec(meta_prop(html, "og:title") or "")) end
        if title == "" then return nil end

        local summary_html = div_content(html, "summary__content") or div_content(html, "manga-excerpt")
            or div_content(html, "description-summary")
            or div_content(html, "scanim-series-description")   -- thème personnalisé d'Inmortal Scan
        local summary = summary_html and para(summary_html) or ""
        if summary == "" then summary = dec(meta_prop(html, "og:description") or "") end

        local genres = {}
        local gblock = div_content(html, "genres-content") or div_content(html, "manga-genres")
            or div_content(html, "scanim-series-genres") or ""
        for g in gblock:gmatch("<a%s[^>]*>(.-)</a>") do
            local t = clean(g)
            if t ~= "" then genres[#genres + 1] = t end
        end

        local image = div_content(html, "summary_image") or ""
        local cover = img_src(image:match("<img%s[^>]*>"))
            or img_src(html:match("<img%s[^>]-scanim%-series%-cover__image[^>]*>"))   -- thème d'Inmortal Scan (les romans n'ont pas d'og:image)
            or meta_prop(html, "og:image")
        local status = field(html, "estado", "status")
        if status == "" then   -- thème personnalisé d'Inmortal Scan : <span class="scanim-series-status">…</span>
            status = clean(html:match('class="scanim%-series%-status"[^>]*>(.-)</span>') or "")
        end
        local author = field(html, "autor", "author")
        if author == "-" then author = "" end
        -- Note moyenne du site (« 4,5 » ; virgule décimale possible) : <strong class="score font-meta total_votes">
        local rating = tonumber(((html:match('class="score font%-meta total_votes"[^>]*>%s*([%d%.,]+)%s*<') or ""):gsub(",", ".")))
        if rating and (rating <= 0 or rating > 10) then rating = nil end
        return html, mpath, slug, {
            name = title, path = mpath, summary = summary, genres = genres, author = author,
            status = status, rating = rating,
            cover = cover and escape_url(abs(cover)) or nil,
        }
    end

    local function parse_novel_meta(path)
        local _, _, _, m = load_manga(path)
        if not m then return nil end
        m.total_chapters = 0
        return m
    end

    local function parse_novel(path)
        local html, mpath, _, m = load_manga(path)
        if not m then
            logger.err(NAME .. ": fiche introuvable", tostring(path))
            return nil
        end
        local list, locked = {}, 0
        local ajax = post(BASE .. mpath .. "ajax/chapters/", BASE .. mpath)
        if ajax then list, locked = chapter_list(ajax, mpath) end
        if #list == 0 then -- certains sites listent les chapitres dans la fiche elle-même
            local l2, k2 = chapter_list(html, mpath)
            if #l2 > 0 or k2 > 0 then list, locked = l2, k2 end
        end
        -- Le badge « Ads » est ajouté par JavaScript : la liste du site n'a aucun repère. En revanche
        -- chaque page de chapitre contient la liste des chapitres à pub (window.VelnioChaptersUI) :
        -- on la lit sur les derniers chapitres et on retire ces chapitres.
        if #list > 0 then
            local ads
            for i = #list, math.max(1, #list - 2), -1 do
                local ch = get(list[i].path)
                local arr = ch and ch:match("VelnioChaptersUI%s*=%s*{.-\"chapters\"%s*:%s*(%b[])")
                if arr then
                    ads = {}
                    for u in arr:gmatch('"([^"]+)"') do
                        local pth = site_path((u:gsub("\\/", "/")))
                        if pth then ads[pth:gsub("/+$", "")] = true end
                    end
                    break
                end
            end
            if ads then
                local kept = {}
                for _, c in ipairs(list) do
                    if ads[(c.path:gsub("/+$", ""))] then locked = locked + 1 else kept[#kept + 1] = c end
                end
                list = kept
            end
        end
        for i, c in ipairs(list) do c.chapter_number = i end
        m.chapters, m.totalPages = list, 1
        if #list == 0 then
            local msg = locked > 0 and T("⚠ Ce manga n'a que des chapitres payants.")
                or T("⚠ Aucun chapitre reconnu sur la page.")
            m.summary = msg .. "\n\n" .. (m.summary or "")
        end
        return m
    end


    -- ── avis : commentaires de la fiche (plugin « Disqus-like comments ») ──
    -- Ils sont déjà dans le HTML de la fiche : <div class="dlc-comment" data-comment-id=".." data-depth="0">
    -- avec dlc-comment-author / dlc-comment-date / dlc-comment-content / dlc-vote-score. Les réponses ont
    -- un data-depth plus grand ; on les rattache au dernier commentaire du niveau au-dessus (le HTML peut
    -- les imbriquer ou non : on découpe simplement à chaque début de commentaire).
    local REL_UNITS = {
        { "segundo", 1 }, { "second", 1 }, { "minuto", 60 }, { "minute", 60 }, { "hora", 3600 }, { "hour", 3600 },
        { "dia", 86400 }, { "day", 86400 }, { "semana", 604800 }, { "week", 604800 },
        { "mes", 2592000 }, { "month", 2592000 }, { "ano", 31536000 }, { "year", 31536000 },
    }
    local MONTHS = {
        enero = 1, febrero = 2, marzo = 3, abril = 4, mayo = 5, junio = 6, julio = 7, agosto = 8,
        septiembre = 9, setiembre = 9, octubre = 10, noviembre = 11, diciembre = 12,
        january = 1, february = 2, march = 3, april = 4, may = 5, june = 6, july = 7, august = 8,
        september = 9, october = 10, november = 11, december = 12,
    }
    -- « 13 horas atrás », « hace 2 días », « 12/03/2026 », « 2026-03-12 », « 29 julio, 2026 at 6:59 pm » → timestamp (nil si illisible).
    local function when_to_epoch(txt)
        local s = trim(txt or ""):lower():gsub("á", "a"):gsub("é", "e"):gsub("í", "i"):gsub("ó", "o"):gsub("ú", "u"):gsub("ñ", "n")
        if s == "" then return nil end
        local y, m, d = s:match("^(%d%d%d%d)-(%d%d)-(%d%d)")
        if not y then d, m, y = s:match("(%d%d?)/(%d%d?)/(%d%d%d%d)") end
        if y then return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }) end
        local dd, mon, yy = s:match("(%d%d?)%s+(%a+),?%s+(%d%d%d%d)")
        if dd and MONTHS[mon] then
            return os.time({ year = tonumber(yy), month = MONTHS[mon], day = tonumber(dd), hour = 12 })
        end
        local n = tonumber(s:match("(%d+)")) or ((s:find("%f[%a]una?%f[%A]") or s:find("%f[%a]an?%f[%A]")) and 1) or nil
        if not n then
            if s:find("ahora") or s:find("now") or s:find("instante") then return os.time() end
            return nil
        end
        for _, u in ipairs(REL_UNITS) do
            if s:find("%f[%a]" .. u[1]) then return os.time() - n * u[2] end
        end
        return nil
    end

    -- Commentaires WordPress standard : <ol class="comment-list"><li class="comment … depth-N" id="comment-ID">
    -- avec .comment-avatar (img), .fn (auteur), .comment-content, .comment-metadata (date). Les réponses sont
    -- des <li> de profondeur plus grande ; on coupe à chaque début de commentaire (comme pour dlc-*).
    local function wp_comments(html)
        local starts = {}
        for at, tag in html:gmatch("()<li%s+([^>]-)>") do
            local id = tag:match('id="comment%-(%d+)"')
            if id and tag:find("comment", 1, true) then
                starts[#starts + 1] = { at = at, id = id, depth = math.max(0, (tonumber(tag:match("depth%-(%d+)")) or 1) - 1) }
            end
        end
        local out, last_at_depth = {}, {}
        for i, st in ipairs(starts) do
            local block = html:sub(st.at, (starts[i + 1] and starts[i + 1].at or #html + 1) - 1)
            local content = block:match('class="comment%-content[^"]*"[^>]*>(.-)</div>')
            content = content and para(content) or ""
            if content ~= "" then
                local author = clean(block:match('class="[^"]*%f[%w]fn%f[%W][^"]*"[^>]*>(.-)</') or "")
                local when = clean(block:match('class="comment%-metadata"[^>]*>.-<a[^>]*>(.-)</a>') or "")
                local avatar = img_src(block:match('class="comment%-avatar"[^>]*>%s*(<img%s[^>]*>)'))
                out[#out + 1] = {
                    id = st.id, depth = st.depth, parent_id = st.depth > 0 and last_at_depth[st.depth - 1] or nil,
                    author = author ~= "" and author or nil, content = content,
                    date = when_to_epoch(when), likes = 0,
                    avatar = avatar and escape_url(abs(avatar)) or nil,
                }
                last_at_depth[st.depth] = st.id
            end
        end
        return out
    end

    local function parse_reviews(path, page, _sort)
        local empty = { reviews = {}, has_more = false }
        if (tonumber(page) or 1) > 1 then return empty end   -- une seule page : tout est dans la fiche
        path = site_path(path)
        if not path then empty.error = "unreachable"; return empty end
        local html, err = get(path)
        if not html then empty.error = err or "network"; return empty end

        local starts = {}
        for at, class, rest in html:gmatch('()<div%s+class="([^"]*)"([^>]*)>') do
            if (" " .. class .. " "):find(" dlc-comment ", 1, true) and rest:find("data%-comment%-id") then
                starts[#starts + 1] = { at = at, tag = rest }
            end
        end
        local out, last_at_depth = {}, {}
        for i, st in ipairs(starts) do
            local block = html:sub(st.at, (starts[i + 1] and starts[i + 1].at or #html + 1) - 1)
            local content = block:match('class="dlc%-comment%-content[^"]*"[^>]*>(.-)</div>')
            content = content and para(content) or ""
            if content ~= "" then
                local id = attr(st.tag, "data-comment-id")
                local depth = tonumber(attr(st.tag, "data-depth")) or 0
                local author = clean(block:match('class="dlc%-comment%-author[^"]*"[^>]*>(.-)</span>') or "")
                local when = clean(block:match('class="dlc%-comment%-date[^"]*"[^>]*>(.-)</span>') or "")
                local score = tonumber(block:match('class="dlc%-vote%-score[^"]*"[^>]*>%s*(%-?%d+)')) or 0
                local avatar = img_src(block:match('class="dlc%-comment%-avatar"[^>]*>%s*(<img%s[^>]*>)'))
                local rev = {
                    id = id, depth = depth, parent_id = depth > 0 and last_at_depth[depth - 1] or nil,
                    author = author ~= "" and author or nil, content = content,
                    date = when_to_epoch(when), likes = math.max(0, score),
                    avatar = avatar and escape_url(abs(avatar)) or nil,
                }
                if id then last_at_depth[depth] = id end
                out[#out + 1] = rev
            end
        end
        if #out == 0 then out = wp_comments(html) end
        return { reviews = out, has_more = false }
    end

    function ext:parseNovelMeta(path) return parse_novel_meta(path) end
    function ext:parseNovel(path) return parse_novel(path) end
    if REVIEWS then function ext:parseReviews(path, page, sort) return parse_reviews(path, page, sort) end end

    -- ── pages du chapitre ──
    local function chapter_images(path)
        path = site_path(path)
        if not path then return nil, "chapter_unreachable" end
        local html = get(path)
        if not html then return nil, "chapter_unreachable" end
        local images, seen = {}, {}
        for tag in html:gmatch("<img%s[^>]*>") do
            if tag:find("wp-manga-chapter-img", 1, true) then
                local u = abs(img_src(tag))
                if u and not seen[u] then
                    seen[u] = true
                    images[#images + 1] = escape_url(u)
                end
            end
        end
        if #images == 0 then
            -- Chapitre « avec pub » (plugin Velnio) : le site exige un parcours publicitaire dans un
            -- navigateur avant d'afficher les images ; la liseuse ne peut pas le faire.
            if html:find("velnio-gate", 1, true) then return nil, "ad_gate" end
            return nil, "no_pages"
        end
        return { images = images, headers = { ["User-Agent"] = UA, ["Referer"] = BASE .. "/" } }
    end

    local MANGA_NOTICE = "<p>" .. T("Ce chapitre est un manga : il s'ouvre dans le lecteur d'images.") .. "</p>"

    -- Texte d'un chapitre de roman : les paragraphes de la zone de lecture (publicités et scripts retirés).
    local function chapter_text(path)
        path = site_path(path)
        if not path then return nil, "chapter_unreachable" end
        local html = get(path)
        if not html then return nil, "chapter_unreachable" end
        local body = div_content(html, "text-left") or div_content(html, "reading-content")
            or div_content(html, "entry-content_wrap")
        if not body then return nil, "chapter_content_not_found" end
        body = body:gsub("<script.-</script>", ""):gsub("<style.-</style>", ""):gsub("<noscript.-</noscript>", "")
            :gsub("<ins[^>]*>.-</ins>", ""):gsub("<iframe.-</iframe>", "")
        local paras = {}
        for ptag in body:gmatch("<p[^>]*>.-</p>") do
            if clean(ptag) ~= "" then paras[#paras + 1] = ptag end
        end
        if #paras == 0 then
            local txt = para(body)
            if txt == "" then return nil, "chapter_content_not_found" end
            for line in (txt .. NL):gmatch("(.-)" .. NL) do
                if line ~= "" then paras[#paras + 1] = "<p>" .. line .. "</p>" end
            end
        end
        return table.concat(paras, NL)
    end

    function ext:parseChapterImages(path) return chapter_images(path) end
    function ext:parseChapter(path)
        if MIXED then return chapter_text(path) end   -- ne devrait pas arriver : les titres passent par les sources filles
        return MANGA_NOTICE
    end

    -- ── adresse du site modifiable (Sources ▸ ⚙) ──
    function ext:setHost(h)
        h = clean_host(h)
        if not h then return false end
        HOST, BASE, self.site = h, "https://" .. h, "https://" .. h
        for _, part in pairs(PARTS) do part.site = BASE end
        if Bypass then Bypass.register(h) end
        pcall(function() require("sefirah_settings"):setExt(ID, "host", h) end)
        return true
    end
    function ext:settingsRows(ctx)
        local P = require("ui.panel")
        local UIManager = require("ui/uimanager")
        local InfoMessage = require("ui/widget/infomessage")
        local InputDialog = require("ui/widget/inputdialog")
        local self_ = self
        local function apply(h)
            if self_:setHost(h) then
                pcall(function() require("core.extmgr").refreshSite(ID, BASE) end)
                UIManager:show(InfoMessage:new{ text = T("Adresse enregistrée : ") .. BASE, timeout = 3 })
                ctx.reopen()
            else
                UIManager:show(InfoMessage:new{ text = T("Adresse invalide (ex. ") .. DEFAULT_HOST .. ")" })
            end
        end
        return {
            P.makeRow(T("Adresse du site : ") .. HOST, { callback = function()
                local dlg
                dlg = InputDialog:new{
                    title = T("Adresse du site"), input = HOST, input_hint = DEFAULT_HOST,
                    buttons = {{
                        { text = T("Annuler"), callback = function() UIManager:close(dlg) end },
                        { text = T("Enregistrer"), is_enter_default = true, callback = function()
                            local v = dlg:getInputText(); UIManager:close(dlg); apply(v) end },
                    }},
                }
                UIManager:show(dlg); dlg:onShowKeyboard()
            end }),
            P.makeRow(T("Rétablir l'adresse par défaut (") .. DEFAULT_HOST .. ")", { callback = function() apply(DEFAULT_HOST) end }),
        }
    end

    -- ── extension mixte : deux sources filles (manga / roman) ──
    -- Chacune a son propre type, donc le lecteur d'images, le lecteur de texte, la Bibliothèque et les
    -- téléchargements de Sefirah fonctionnent sans changement. Parcourir ouvre un titre avec l'id de sa
    -- source fille (champ source_id des éléments de liste). Voir core/extmgr.lua (register_children).
    if MIXED then
        for _, kind in ipairs({ "manga", "novel" }) do
            local part = { id = CHILD_ID[kind], name = NAME, site = BASE, lang = LANG, version = VERSION,
                type = (kind == "manga") and "manga" or nil, hasReviews = REVIEWS, chapterCommentsPanel = false,
                popularFilters = {}, searchFilters = {} }
            function part:parseNovelMeta(path) return parse_novel_meta(path) end
            function part:parseNovel(path) return parse_novel(path) end
            if REVIEWS then function part:parseReviews(path, page, sort) return parse_reviews(path, page, sort) end end
            function part:popularNovels(page) return ext:popularNovels(page, { filters = { type = kind } }) end
            function part:searchNovels(term, page) return ext:searchNovels(term, page) end
            if kind == "manga" then
                function part:parseChapterImages(path) return chapter_images(path) end
                function part:parseChapter() return MANGA_NOTICE end
            else
                function part:parseChapter(path) return chapter_text(path) end
            end
            PARTS[kind] = part
        end
        ext.parts = { PARTS.manga, PARTS.novel }
    end

    return ext
end

return M