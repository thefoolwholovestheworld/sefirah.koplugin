-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.
local T = require("core.i18n").T

-- Onglet Parcourir : sélecteur de source → liste de romans.
local UIManager   = require("ui/uimanager")
local InputDialog = require("ui/widget/inputdialog")
local InfoMessage = require("ui/widget/infomessage")
local Online      = require("core.online")
local ExtMgr      = require("core.extmgr")
local Adult  = require("core.adult")   -- filtre +18 (bloqué par défaut)
local Uniq   = require("core.uniq")   -- anti-doublons des listes (toutes extensions)
local Covers      = require("core.covers")
local Settings    = require("sefirah_settings")
local P           = require("ui.panel")
local LangFilter  = require("ui.lang_filter")
local I18n        = require("core.i18n")

-- Filtres de langue des sources multilingues (« lang » : MangaDex, WEBTOON, Wattpad ;
-- « language » : AO3). Leur valeur par défaut est la langue de Sefirah quand la source
-- la propose, sinon le défaut déclaré par l'extension.
local LANG_KEYS = { lang = true, language = true, langs = true }  -- « langs » : sélection multiple (LNCrawler)
local function filter_default(f)
    if LANG_KEYS[f.key] and type(f.options) == "table" and #f.options > 0 then
        return I18n.matchLanguage(f.options) or f.default
    end
    return f.default
end

local Browse = {}
Browse.on_novel_tap = nil

Browse._state       = "picker"
Browse._source_id   = nil
Browse._novels      = {}
Browse._page        = 1
Browse._picker_page = 1
Browse._search      = nil
-- Mode de la recherche en cours : nil / "title" = titre, "author" = auteur.
Browse._search_mode = nil

-- Écran propre aux sources qui déclarent ext.fandomList (AO3) :
-- « fandoms » (cases paginées, ouverture instantanée).
Browse._fandom_items = {}
Browse._fpage        = 1

-- Recherche dans toutes les sources (état « global ») : résultats agrégés
-- { { source_id, source_name, novel }, ... }, paginés en liste texte.
Browse._gresults    = {}
Browse._gterm       = nil
Browse._gmode       = nil
Browse._gpage       = 1

-- Sélections de filtres « Populaire » par source (ex. catégorie/période de
-- classement), indexées par source_id → { [filter_key] = selected_option_id }.
-- Une extension déclare ses filtres via `ext.popularFilters` (voir plus bas) ;
-- une extension qui ne le déclare pas n'a simplement pas cette icône.
Browse._filters = {}

-- Fait correspondre une « page app » à l'écran (ce à quoi Next/Prev/`p.N` font référence) à la première
-- page côté source à récupérer pour elle. Une page source renvoie souvent
-- moins de romans que ce que la grille peut afficher sur un écran (ex. 3
-- romans par page source contre 2 rangées × 3 colonnes = 6 emplacements à l'écran), donc une
-- page app est remplie en tirant autant de pages source consécutives que nécessaire.
-- Réinitialisé à {[1] = 1} chaque fois que la page 1 est (re)affichée — nouvelle source, nouvelle recherche,
-- ou retour au début.
Browse._page_start = { [1] = 1 }
-- Romans restants d’une page source quand elle contient plus de 6 romans.
-- Cela évite de sauter les romans 7, 8, 9… lorsque l’écran ne doit afficher
-- que 6 romans par page.
Browse._page_buffer = {}

-- Limite de sécurité sur le nombre de récupérations côté source qu'une page app enchaînera
-- au cas où une source continuerait à renvoyer de minuscules pages non vides.
local MAX_SRC_FETCHES = 6

local _fetch_id = 0
local _prefetch_token = 0

-- BlitBuffers de couvertures pour la page actuellement affichée, libérés à chaque reconstruction.
local _cover_bbs = {}
local function free_covers()
    for _, bb in ipairs(_cover_bbs) do
        if bb then bb:free() end
    end
    _cover_bbs = {}
end

-- Romans dont la récupération de couverture a déjà réussi/échoué cette session, indexés
-- par source_id|path, pour qu'une reconstruction ne les redemande pas sans arrêt.
local _cover_prefetch_done = {}

local function browse_grid_rows() return P.GRID_ROWS or 2 end

-- Taille des couvertures d'une grille : taille normale si elle tient ; sinon 90 %
-- (comportement historique, 2 rangées) ; sinon ajustement exact à la hauteur dispo.
local function fit_cover(base_w, base_h, rows, content_h, extra)
    extra = extra or 0
    local function need_for(ch) return rows * (ch + P.GRID_TITLE_H + extra + P.GRID_CELL_PAD) + P.GRID_BOTTOM_GAP end
    if need_for(base_h) <= content_h then return base_w, base_h end
    if rows <= 2 then
        local w = math.floor(base_w * 0.9)
        return w, math.floor(w * 1.45)
    end
    local per_row = math.floor((content_h - P.GRID_BOTTOM_GAP) / rows)
    local h = math.max(40, math.min(base_h, per_row - P.GRID_TITLE_H - extra - P.GRID_CELL_PAD))
    return math.floor(h / 1.45), h
end

local function rebuild()
    require("ui.main_widget").show("browse")
end

local function novel_key(source_id, novel)
    return source_id .. "|" .. (novel.path or novel.sourceUrl or "")
end

-- Télécharge (et met en cache disque) les couvertures pour tout `novels` pas encore en cache,
-- puis reconstruit pour que la grille se redessine avec les vraies couvertures au lieu des
-- espaces réservés. Ne fait rien de coûteux une fois que tout sur la page est en cache.
local function prefetch_missing_covers(source_id, novels)
    local site = (ExtMgr.getMeta(source_id) or {}).site
    local missing = {}
    for _, novel in ipairs(novels) do
        local key  = novel_key(source_id, novel)
        local path = novel.path or novel.sourceUrl or ""
        if novel.cover and novel.cover ~= "" and not _cover_prefetch_done[key] then
            if not require("core.db").loadCoverCache(source_id, path)
                or tostring(novel.cover):match("^local:") then
                table.insert(missing, novel)
            end
        end
    end
    if #missing == 0 then return end

    _prefetch_token = _prefetch_token + 1
    local my_token = _prefetch_token

    Online.run(function()
        if my_token ~= _prefetch_token then return end
        local loading = InfoMessage:new{ text = T("Chargement des couvertures…") }
        UIManager:show(loading)
        -- Voie rapide : toutes les couvertures manquantes se téléchargent EN MÊME TEMPS
        -- (sous-processus). La latence réseau ne se paie qu'une fois, pas 6 fois.
        local Parallel = require("core.parallel")
        if Parallel.available() then
            local jobs = {}
            for _, novel in ipairs(missing) do
                local path = novel.path or novel.sourceUrl or ""
                local cover = novel.cover
                jobs[#jobs + 1] = function()
                    Covers.prefetchRaw(source_id, path, cover, site)
                end
                _cover_prefetch_done[novel_key(source_id, novel)] = true
            end
            local started = Parallel.run(jobs, function()
                UIManager:close(loading)
                if my_token == _prefetch_token then rebuild() end
            end, 25)
            if started then return end
        end

        local idx, fails = 0, 0
        -- Repli séquentiel : une couverture par tick : l'interface reste réactive entre deux
        -- téléchargements, et on abandonne si l'utilisateur a changé de page.
        local function step()
            if my_token ~= _prefetch_token then
                UIManager:close(loading)
                return
            end
            idx = idx + 1
            local novel = missing[idx]
            if not novel then
                UIManager:close(loading)
                rebuild()
                return
            end
            local key  = novel_key(source_id, novel)
            local path = novel.path or novel.sourceUrl or ""
            local got = Covers.prefetchRaw(source_id, path, novel.cover, site)
            _cover_prefetch_done[key] = true
            fails = got and 0 or (fails + 1)
            if fails >= 2 then
                -- Serveur d'images lent ou injoignable : on n'attend pas les autres
                -- (elles sont marquées « essayées » pour ne pas réessayer en boucle).
                for k = idx + 1, #missing do
                    _cover_prefetch_done[novel_key(source_id, missing[k])] = true
                end
                UIManager:close(loading)
                rebuild()
                return
            end
            UIManager:scheduleIn(0.02, step)
        end
        UIManager:scheduleIn(0.05, step)
    end)
end

-- Variante multi-sources (recherche globale) : entries = { {source_id, novel}, ... }.
local function prefetch_entries_covers(entries)
    local missing = {}
    for _, e in ipairs(entries) do
        local sid, novel = e.source_id, e.novel
        local key  = novel_key(sid, novel)
        local path = novel.path or novel.sourceUrl or ""
        if novel.cover and novel.cover ~= "" and not _cover_prefetch_done[key] then
            if not require("core.db").loadCoverCache(sid, path)
                or tostring(novel.cover):match("^local:") then
                table.insert(missing, e)
            end
        end
    end
    if #missing == 0 then return end

    _prefetch_token = _prefetch_token + 1
    local my_token = _prefetch_token

    Online.run(function()
        if my_token ~= _prefetch_token then return end
        local loading = InfoMessage:new{ text = T("Chargement des couvertures…") }
        UIManager:show(loading)
        local function fetch(e)
            local novel = e.novel
            local site = (ExtMgr.getMeta(e.source_id) or {}).site
            return Covers.prefetchRaw(e.source_id, novel.path or novel.sourceUrl or "", novel.cover, site)
        end
        local Parallel = require("core.parallel")
        if Parallel.available() then
            local jobs = {}
            for _, e in ipairs(missing) do
                jobs[#jobs + 1] = function() fetch(e) end
                _cover_prefetch_done[novel_key(e.source_id, e.novel)] = true
            end
            local started = Parallel.run(jobs, function()
                UIManager:close(loading)
                if my_token == _prefetch_token then rebuild() end
            end, 25)
            if started then return end
        end
        local idx, fails = 0, 0
        local function step()
            if my_token ~= _prefetch_token then UIManager:close(loading); return end
            idx = idx + 1
            local e = missing[idx]
            if not e then UIManager:close(loading); rebuild(); return end
            local got = fetch(e)
            _cover_prefetch_done[novel_key(e.source_id, e.novel)] = true
            fails = got and 0 or (fails + 1)
            if fails >= 2 then
                for k = idx + 1, #missing do
                    _cover_prefetch_done[novel_key(missing[k].source_id, missing[k].novel)] = true
                end
                UIManager:close(loading)
                rebuild()
                return
            end
            UIManager:scheduleIn(0.02, step)
        end
        UIManager:scheduleIn(0.05, step)
    end)
end

-- Clavier propre à une source : une extension peut déclarer
--   ext.keyboardLayouts = { "zh_CN", "zh" }   -- par ordre de préférence
-- (codes de disposition du clavier virtuel de KOReader : zh_CN = pinyin,
-- zh = traits). On active la première disposition réellement disponible dans
-- CETTE version de KOReader le temps de la saisie, puis on remet l'ancien
-- réglage à la fermeture de la boîte : le clavier des autres sources et de
-- KOReader n'est pas modifié. Renvoie la fonction de restauration.
local function use_source_keyboard(ext)
    local noop = function() end
    local wanted = ext and ext.keyboardLayouts
    if type(wanted) ~= "table" or not G_reader_settings then return noop end

    local ok, VK = pcall(require, "ui/widget/virtualkeyboard")
    local known = ok and type(VK) == "table" and VK.lang_to_keyboard_layout or nil
    if not known then return noop end

    local chosen
    for _, code in ipairs(wanted) do
        if known[code] then chosen = code; break end
    end
    if not chosen then return noop end

    local previous = G_reader_settings:readSetting("keyboard_layout")
    G_reader_settings:saveSetting("keyboard_layout", chosen)
    local restored = false
    return function()
        if restored then return end
        restored = true
        if previous then
            G_reader_settings:saveSetting("keyboard_layout", previous)
        else
            G_reader_settings:delSetting("keyboard_layout")
        end
    end
end

local function open_search()
    local sid  = Browse._source_id
    local meta = ExtMgr.getMeta(sid) or {}
    local ext  = ExtMgr.get(sid)
    -- Doit être fait AVANT InputDialog:new : le clavier lit le réglage à sa création.
    local restore_keyboard = use_source_keyboard(ext)
    local dlg
    local buttons = {
        { text = T("Annuler"), callback = function() UIManager:close(dlg) end },
    }
    -- « Auteur » : seulement pour les sources qui savent vraiment chercher par auteur.
    if ext and ext.searchByAuthor then
        buttons[#buttons + 1] = {
            text     = T("Auteur"),
            callback = function()
                local term = dlg:getInputText()
                UIManager:close(dlg)
                if term and term ~= "" then
                    Browse._search      = term
                    Browse._search_mode = "author"
                    Browse.fetchAndShow(sid, 1, term)
                end
            end,
        }
    end
    buttons[#buttons + 1] = {
        text             = T("Titre"),
        is_enter_default = true,
        callback         = function()
            local term = dlg:getInputText()
            UIManager:close(dlg)
            if term and term ~= "" then
                Browse._search      = term
                Browse._search_mode = nil
                Browse.fetchAndShow(sid, 1, term)
            end
        end,
    }
    dlg = InputDialog:new{
        title      = T("Rechercher — ") .. (meta.name or sid),
        input_hint = (ext and ext.searchHint) or T("Titre du roman..."),
        buttons    = { buttons },
    }
    -- Quelle que soit la façon dont la boîte se ferme (boutons, tap à côté,
    -- touche retour), on restaure le clavier d'origine.
    local orig_close = dlg.onCloseWidget
    dlg.onCloseWidget = function(self_, ...)
        restore_keyboard()
        if orig_close then return orig_close(self_, ...) end
    end
    UIManager:show(dlg)
end

-- ── Recherche globale (toutes les sources visibles, donc filtrées par langue) ──

local MAX_PER_SOURCE = 30

-- Normalisation pour la comparaison de titres : minuscules, ponctuation ASCII
-- retirée, espaces multiples réduits. Les caractères non ASCII (accents,
-- caractères chinois…) sont conservés tels quels.
local function norm_title(s)
    s = tostring(s or ""):lower():gsub("%p", " "):gsub("%s+", " ")
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Distance de Levenshtein bornée (octets) : renvoie true si a et b diffèrent d'au
-- plus `maxd` éditions. Sert à tolérer une faute de frappe (« shadw slave »).
local function within_edits(a, b, maxd)
    local la, lb = #a, #b
    if math.abs(la - lb) > maxd then return false end
    if la == 0 or lb == 0 then return math.max(la, lb) <= maxd end
    local prev, cur = {}, {}
    for j = 0, lb do prev[j] = j end
    for i = 1, la do
        cur[0] = i
        local row_min = cur[0]
        local ca = a:byte(i)
        for j = 1, lb do
            local cost = (ca == b:byte(j)) and 0 or 1
            local v = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
            cur[j] = v
            if v < row_min then row_min = v end
        end
        if row_min > maxd then return false end
        prev, cur = cur, prev
    end
    return prev[lb] <= maxd
end

-- Score de correspondance entre un texte (titre ou auteur) et le terme saisi :
--   4 = identique (espaces/ponctuation ignorés : « Sailormoon » = « Sailor Moon »)
--   3 = le texte contient le terme (« sailor » → « Sailor Moon »)
--   2 = tous les mots du terme sont présents, dans n'importe quel ordre
--   1 = faute de frappe légère
--   0 = aucune correspondance
local function match_score(text, term)
    local nt, nq = norm_title(text), norm_title(term)
    if nq == "" or nt == "" then return 0 end
    if nt == nq then return 4 end
    local ct = nt:gsub("%s+", "")
    local cq = nq:gsub("%s+", "")
    if ct == cq then return 4 end
    if ct:find(cq, 1, true) then return 3 end
    local all_words = true
    for w in nq:gmatch("%S+") do
        if not nt:find(w, 1, true) then all_words = false; break end
    end
    if all_words then return 2 end
    if #cq >= 5 and within_edits(ct, cq, (#cq >= 9) and 2 or 1) then return 1 end
    return 0
end

-- Requêtes envoyées au site pour un terme : le terme tel quel, puis (seulement si
-- rien n'a été trouvé) une version raccourcie — « sailormoon » → « sailor » — car
-- la recherche des sites ne trouve pas « Sailor Moon » avec « sailormoon ».
local function query_variants(term)
    local variants = { term }
    local chars = {}
    for ch in term:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
    if term:find("%s") then
        -- Plusieurs mots : on essaie chaque mot seul (« shadw slave » → « shadw », « slave »),
        -- car la faute de frappe n'est souvent que dans l'un d'eux.
        local n = 0
        for w in term:gmatch("%S+") do
            if #w >= 4 and n < 3 then variants[#variants + 1] = w; n = n + 1 end
        end
    elseif #chars >= 6 then
        local n = math.max(4, math.floor(#chars * 0.6))
        variants[#variants + 1] = table.concat(chars, "", 1, n)
    end
    return variants
end

-- Lance la recherche d'une source selon le mode (titre / auteur).
local function source_search(ext, q, mode)
    if mode == "author" and ext.searchByAuthor then
        return ext:searchByAuthor(q, 1)
    end
    return ext.searchNovels(ext, q, 1)
end

function Browse.globalSearch(term, mode)
    if not term or term == "" then return end
    term = term:gsub("%*", ""):gsub("^%s+", ""):gsub("%s+$", "")   -- « sailor* » = « sailor »
    if term == "" then return end
    mode = (mode == "author") and "author" or nil
    local sources = ExtMgr.visible()
    if #sources == 0 then
        local msg = (#ExtMgr.installed() == 0)
            and T("Aucune source installée — allez dans l'onglet Sources")
            or  T("Aucune source pour ce filtre de langue.")
        UIManager:show(InfoMessage:new{ text = msg, timeout = 3 })
        return
    end

    _fetch_id = _fetch_id + 1
    local my_id = _fetch_id

    Online.run(function()
        if my_id ~= _fetch_id then return end

        local results, failed = {}, 0
        local i, progress = 0, nil

        local function finish()
            if progress then UIManager:close(progress); progress = nil end
            if #results == 0 then
                UIManager:show(InfoMessage:new{
                    text = (mode == "author" and T("Aucun auteur correspondant à « ") or T("Aucun résultat pour « "))
                        .. term .. T(" »")
                        .. (failed > 0 and (" \n(" .. failed .. T(" source(s) en erreur)")) or ""),
                    timeout = 4,
                })
                return
            end
            -- Meilleures correspondances d'abord (identique > contient > mots > faute de frappe).
            for idx, r in ipairs(results) do r._idx = idx end
            table.sort(results, function(a, b)
                if a.score ~= b.score then return a.score > b.score end
                return a._idx < b._idx
            end)
            Browse._state    = "global"
            Browse._gresults = results
            Browse._gterm    = term
            Browse._gmode    = mode
            Browse._gpage    = 1
            if failed > 0 then
                UIManager:show(InfoMessage:new{ text = failed .. T(" source(s) en erreur ignorée(s)."), timeout = 3 })
            end
            require("ui.main_widget").show("browse")
        end

        local function step()
            if progress then UIManager:close(progress); progress = nil end
            if my_id ~= _fetch_id then return end
            i = i + 1
            if i > #sources then return finish() end

            local m = sources[i]
            progress = InfoMessage:new{
                text = string.format(T("Recherche… (%d/%d)\n%s"), i, #sources, m.name or m.id),
            }
            UIManager:show(progress)
            UIManager:scheduleIn(0.1, function()
                if my_id ~= _fetch_id then
                    if progress then UIManager:close(progress); progress = nil end
                    return
                end
                local ext = ExtMgr.get(m.id)
                if ext and ext.searchNovels then
                    local kept, seen, errored = 0, {}, false
                    for _, q in ipairs(query_variants(term)) do
                        local ok, res = pcall(source_search, ext, q, mode)
                        if ok and res then
                            local novels = res.novels or res
                            if Adult.blocked() then novels = Adult.filterDeep(ext, novels) end   -- fiches lues en parallèle
                            for n = 1, #novels do
                                local nv = novels[n]
                                local key = nv.path or nv.sourceUrl or nv.name or nv.title
                                if not seen[key] then
                                    local score
                                    if mode == "author" then
                                        score = match_score(nv.author or nv.subtitle or "", term)
                                    else
                                        score = match_score(nv.name or nv.title or "", term)
                                    end
                                    if score > 0 and Adult.blocked() and Adult.isAdult(nv) then
                                        seen[key] = true   -- contenu +18 : écarté
                                    elseif score > 0 then
                                        seen[key] = true
                                        table.insert(results, { source_id = m.id, source_name = m.name or m.id, novel = nv, score = score })
                                        kept = kept + 1
                                        if kept >= MAX_PER_SOURCE then break end
                                    end
                                end
                            end
                        else
                            errored = true
                        end
                        -- Résultat trouvé (ou source en erreur) : pas de requête de secours.
                        if kept > 0 or errored then break end
                    end
                    if errored and kept == 0 then failed = failed + 1 end
                end
                UIManager:scheduleIn(0.05, step)
            end)
        end

        step()
    end)
end

function Browse.globalSearchPrompt()
    local dlg
    dlg = InputDialog:new{
        title      = T("Rechercher dans toutes les sources") .. ExtMgr.langTitleSuffix(),
        input_hint = T("Titre ou auteur…"),
        buttons    = {{
            { text = T("Annuler"), callback = function() UIManager:close(dlg) end },
            {
                text     = T("Auteur"),
                callback = function()
                    local term = dlg:getInputText()
                    UIManager:close(dlg)
                    if term and term ~= "" then Browse.globalSearch(term, "author") end
                end,
            },
            {
                text             = T("Titre"),
                is_enter_default = true,
                callback         = function()
                    local term = dlg:getInputText()
                    UIManager:close(dlg)
                    if term and term ~= "" then Browse.globalSearch(term) end
                end,
            },
        }},
    }
    UIManager:show(dlg)
end

local function build_global_rows()
    local res = Browse._gresults
    local use_grid = Settings:get("covers_browse") and true or false
    local rows = {}
    local cap, max_pages

    if use_grid then
        local GRID_ROWS = browse_grid_rows()
        cap = P.GRID_COLS * GRID_ROWS
    else
        cap = math.max(1, math.floor(P.CONTENT_H_NAV / P.ROW_H))
    end
    max_pages = math.max(1, math.ceil(#res / cap))
    if Browse._gpage > max_pages then Browse._gpage = max_pages end
    if Browse._gpage < 1 then Browse._gpage = 1 end
    local first = (Browse._gpage - 1) * cap + 1

    if use_grid then
        local GRID_ROWS = browse_grid_rows()
        local content_h = P.CONTENT_H_NAV
        local function cell_and_need(cover_h)
            local cell_h = cover_h + P.GRID_TITLE_H + P.GRID_SUB_H + P.GRID_CELL_PAD
            return cell_h, GRID_ROWS * cell_h + P.GRID_BOTTOM_GAP
        end
        local cover_w, cover_h = fit_cover(P.GRID_COVER_DISP_W, P.GRID_COVER_DISP_H, GRID_ROWS, content_h, P.GRID_SUB_H)
        local cell_h = cell_and_need(cover_h)

        local page_entries, items = {}, {}
        for i = first, math.min(#res, first + cap - 1) do
            local r = res[i]
            page_entries[#page_entries + 1] = r
            local path = r.novel.path or r.novel.sourceUrl or ""
            local cover_bb = Covers.get(r.source_id, path, nil, nil, cover_w, cover_h)
            if cover_bb then table.insert(_cover_bbs, cover_bb) end
            local who = (Browse._gmode == "author") and (r.novel.author or r.novel.subtitle) or nil
            table.insert(items, {
                title    = r.novel.name or r.novel.title or "?",
                subtitle = (who and who ~= "") and (who .. " · " .. r.source_name) or r.source_name,
                cover_bb = cover_bb,
                cover_w  = cover_w,
                cover_h  = cover_h,
                cell_h   = cell_h,
                callback = function()
                    if Browse.on_novel_tap then Browse.on_novel_tap(r.source_id, r.novel) end
                end,
            })
        end
        table.insert(rows, P.makeCoverGrid(items, cell_h * math.ceil(#items / P.GRID_COLS)))
        prefetch_entries_covers(page_entries)
    else
        for i = first, math.min(#res, first + cap - 1) do
            local r = res[i]
            local who = (Browse._gmode == "author") and (r.novel.author or r.novel.subtitle) or nil
            table.insert(rows, P.makeRow(r.novel.name or r.novel.title or "?", {
                mandatory = (who and who ~= "") and (who .. "  ·  " .. r.source_name) or r.source_name,
                callback  = function()
                    if Browse.on_novel_tap then Browse.on_novel_tap(r.source_id, r.novel) end
                end,
            }))
        end
    end

    local nav = {
        page        = Browse._gpage,
        max_pages   = max_pages,
        show_visual = true,
        on_jump = function(n)
            Browse._gpage = math.max(1, math.min(max_pages, math.floor(tonumber(n) or 1)))
            rebuild()
        end,
        on_prev = Browse._gpage > 1 and function() Browse._gpage = Browse._gpage - 1; rebuild() end or nil,
        on_next = Browse._gpage < max_pages and function() Browse._gpage = Browse._gpage + 1; rebuild() end or nil,
    }
    local title = "« " .. (Browse._gterm or "") .. " » (" .. #res .. ")"
    return rows, title, nav
end

-- Mise à jour d'une source depuis Parcourir (bouton « MAJ »).
local function confirm_update(meta, upd)
    local InfoMessage = require("ui/widget/infomessage")
    UIManager:show(require("ui/widget/confirmbox"):new{
        text = T("Mettre à jour la source ") .. meta.name .. " (v" .. tostring(upd.version) .. ") ?",
        ok_text = T("Mettre à jour"),
        ok_callback = function()
            require("ui/network/manager"):runWhenOnline(function()
                local ok, err = require("core.catalog").install(upd)
                if ok then rebuild() end
                UIManager:show(InfoMessage:new{
                    text = ok and (T("Source mise à jour : ") .. meta.name)
                        or (T("Installation impossible : ") .. tostring(err)),
                    timeout = 3,
                })
            end)
        end,
    })
end

local function pending_updates()
    local Catalog, list = require("core.catalog"), {}
    for _, m in ipairs(ExtMgr.installed()) do
        local upd = Catalog.updateFor(m.id)
        if upd then list[#list + 1] = { meta = m, upd = upd } end
    end
    return list
end

-- Installe toutes les mises à jour, une par une, avec l'avancement à l'écran.
local function update_all()
    require("ui/network/manager"):runWhenOnline(function()
        local InfoMessage = require("ui/widget/infomessage")
        local Catalog = require("core.catalog")
        local list, done, failed = pending_updates(), 0, {}
        local i, info = 0, nil
        local function nxt()
            if info then UIManager:close(info); info = nil end
            i = i + 1
            local item = list[i]
            if not item then
                rebuild()
                local text = string.format(T("%d extension(s) mise(s) à jour."), done)
                if #failed > 0 then text = text .. "\n" .. T("Échec : ") .. table.concat(failed, ", ") end
                UIManager:show(InfoMessage:new{ text = text, timeout = 4 })
                return
            end
            info = InfoMessage:new{ text = string.format(T("Mise à jour %d/%d : %s…"), i, #list, item.meta.name) }
            UIManager:show(info)
            UIManager:forceRePaint()
            UIManager:scheduleIn(0.2, function()
                local ok, res = pcall(Catalog.install, item.upd)
                if ok and res then done = done + 1
                else failed[#failed + 1] = item.meta.name end
                nxt()
            end)
        end
        nxt()
    end)
end

-- Prépare Parcourir pour afficher la page de la liste qui contient cette source.
function Browse.focusSource(id)
    for _, m in ipairs(ExtMgr.installed()) do
        if m.id == id then
            ExtMgr.setKind(ExtMgr.kindOf(id))
            Browse._state, Browse._focus = "picker", id
            return true
        end
    end
    return false
end

local function build_source_picker_rows()
    local SefirahUI  = require("ui.main_widget")
    local installed = ExtMgr.visible()
    local rows = {}

    -- Source demandée mais masquée par le filtre de langues : on l'ajoute en tête.
    local focus, focus_row = Browse._focus, nil
    Browse._focus = nil
    if focus then
        local shown = false
        for _, m in ipairs(installed) do shown = shown or m.id == focus end
        if not shown then
            for _, m in ipairs(ExtMgr.installed()) do
                if m.id == focus then table.insert(installed, 1, m); break end
            end
        end
    end

    if #installed == 0 then
        table.insert(rows, P.makeRow(T("Aucune source installée — allez dans l'onglet Sources"), {
            dim = true,
            callback = function() SefirahUI.show("sources") end,
        }))
        return rows, T("Parcourir"), nil, {
            kind_switch = P.kindSwitch(function() Browse._picker_page = 1; rebuild() end, { scope = "installed", mixed = true }),
        }
    end

    for _, meta in ipairs(installed) do
        local m = meta
        local upd = require("core.catalog").updateFor(m.id)
        table.insert(rows, P.makeSourceRow(m.name, (m.lang or "en"):upper(), {
            id        = m.id,
            update_callback = upd and function() confirm_update(m, upd) end or nil,
            callback  = function()
                Browse._source_id = m.id
                Browse._search    = nil
                -- Source avec écran d'accueil (AO3) : on l'affiche tout de
                -- suite, SANS aucune requête réseau.
                local x = ExtMgr.get(m.id)
                if x and x.fandomList then
                    Browse.openFandoms()
                    return
                end
                Browse.fetchAndShow(m.id, 1, nil)
            end,
            hold_callback = function()
                ExtMgr.uninstall(m.id)
                Browse._picker_page = 1
                rebuild()
            end,
        }))
        if m.id == focus then focus_row = rows[#rows] end
    end

    -- Pagination : avec 15 sources natives + NovelFrance, la liste ne tient pas sur
    -- un seul écran. Auparavant elle était simplement tronquée à ce qui rentrait
    -- (cf. le bloc de troncature ci-dessous, maintenant retiré) et le reste des
    -- sources était invisible et inatteignable. Même mécanisme page/nav que
    -- l'onglet Sources (ui/sources.lua) : Suivant/Précédent, glisser gauche/droite.
    -- Pagination par hauteur RÉELLE des lignes (pas un compte deviné) : la
    -- barre Bibliothèque / Parcourir / Sources est ancrée en bas de l'écran et
    -- ne doit jamais être chevauchée/rognée par la liste des extensions. On
    -- empile les lignes une à une par leur hauteur réelle jusqu'à P.CONTENT_H
    -- (moins une marge de sécurité P.MARGIN), quitte à laisser une extension
    -- de moins sur la page plutôt que de risquer un débordement.
    local budget = P.CONTENT_H - P.MARGIN
    -- « Tout mettre à jour » : en haut de chaque page, dès qu'une mise à jour attend.
    local pending, all_row = #pending_updates(), nil
    if pending > 0 then
        all_row = P.makeUpdateAllRow(string.format(T("Tout mettre à jour (%d)"), pending), update_all)
        budget = budget - all_row:getSize().h
    end
    local pages, cur, used = {}, {}, 0
    for _, r in ipairs(rows) do
        local h = r:getSize().h
        if used + h > budget and #cur > 0 then
            table.insert(pages, cur)
            cur, used = {}, 0
        end
        table.insert(cur, r)
        used = used + h
    end
    table.insert(pages, cur)

    local max_pages = #pages
    if focus_row then
        for i, page_rows in ipairs(pages) do
            for _, r in ipairs(page_rows) do
                if r == focus_row then Browse._picker_page = i end
            end
        end
    end
    if Browse._picker_page > max_pages then Browse._picker_page = max_pages end
    local visible = pages[Browse._picker_page]
    if all_row then table.insert(visible, 1, all_row) end

    local nav = max_pages > 1 and {
        page        = Browse._picker_page,
        max_pages   = max_pages,
        -- Pas de barre 1/M ni de flèches : l'espace reste disponible pour les extensions.
        -- Le panneau conserve néanmoins `nav`, donc le glissement gauche/droite fonctionne.
        show_visual = false,
        on_prev   = Browse._picker_page > 1 and function() Browse._picker_page = Browse._picker_page - 1; rebuild() end or nil,
        on_next   = Browse._picker_page < max_pages and function() Browse._picker_page = Browse._picker_page + 1; rebuild() end or nil,
    } or nil

    local actions = {
        kind_switch = P.kindSwitch(function() Browse._picker_page = 1; rebuild() end, { scope = "installed", mixed = true }),
        on_search = Browse.globalSearchPrompt,
        on_lang = function()
            LangFilter.show(function()
                Browse._picker_page = 1
                rebuild()
            end)
        end,
    }

    return visible, T("Parcourir") .. ExtMgr.langTitleSuffix(), nav, actions
end

-- ── Filtres « Populaire » déclarés par l'extension (ex. catégorie/période) ──
-- Contrat attendu, optionnel, sur la table d'extension :
--   ext.popularFilters = {
--       { key = "category", label = "Classement", default = "general",
--         options = { { id = "general", label = "Général" }, ... } },
--       { key = "period",   label = "Période",    default = "all",
--         options = { { id = "week", label = "Semaine" }, ... } },
--   }
-- Chaque groupe est passé tel quel dans `options.filters` à ext:popularNovels.

-- En recherche d'œuvres, une extension peut déclarer ses propres filtres dans
-- `ext.searchFilters` (même format) ; sans cela, pas de bouton filtre en recherche.
local function get_filter_defs(source_id, is_search)
    local ext = ExtMgr.get(source_id)
    if not ext then return nil end
    -- Une liste de filtres vide = pas de filtres (sinon bouton filtre + panneau vide).
    local defs
    if is_search then defs = ext.searchFilters else defs = ext.popularFilters end
    if type(defs) == "table" and #defs == 0 then return nil end
    return defs
end

-- Renvoie (et initialise si besoin, à partir des défauts déclarés par
-- l'extension) la sélection courante de filtres pour cette source.
local function get_filters(source_id, is_search)
    local defs = get_filter_defs(source_id, is_search)
    if not defs then return nil end
    -- Sélection séparée pour la recherche (tri par défaut différent).
    local store = is_search and (source_id .. ":search") or source_id
    local cur = Browse._filters[store]
    if not cur then
        cur = {}
        -- Reprend les derniers filtres choisis (mémorisés entre deux sessions) ;
        -- une valeur qui n'existe plus dans les options connues retombe sur le défaut.
        local saved = (require("sefirah_settings"):get("browse_filters") or {})[store] or {}
        -- Si la langue de Sefirah a changé depuis le dernier enregistrement, les filtres de
        -- langue repartent de la nouvelle langue ; sinon le choix manuel est conservé.
        local ui_changed = saved._ui ~= I18n.lang()
        for _, f in ipairs(defs) do
            local v = saved[f.key]
            if LANG_KEYS[f.key] and ui_changed then v = nil end
            local ok = false
            if v ~= nil then
                if f.multi then
                    ok = type(v) == "string"   -- sélection multiple : « id1,id2,… »
                elseif f.options and #f.options > 0 then
                    for _, o in ipairs(f.options) do
                        if o.id == v then ok = true break end
                    end
                else
                    ok = true -- options chargées plus tard (genres, tags…)
                end
            end
            if ok then cur[f.key] = v else cur[f.key] = filter_default(f) end
        end
        Browse._filters[store] = cur
    end
    return cur
end

-- Mémorise la sélection courante pour la prochaine ouverture.
local function save_filters(source_id, is_search)
    local store = is_search and (source_id .. ":search") or source_id
    local cur = Browse._filters[store]
    if not cur then return end
    local Settings = require("sefirah_settings")
    local all = Settings:get("browse_filters") or {}
    local copy = {}
    for k, v in pairs(cur) do
        if type(v) ~= "table" and type(v) ~= "function" then copy[k] = v end
    end
    copy._ui = I18n.lang()   -- langue de Sefirah au moment du choix (voir get_filters)
    all[store] = copy
    Settings:set("browse_filters", all)
end

-- Remet les filtres d'une source (liste et recherche) par défaut, y compris ceux
-- mémorisés entre deux sessions. Renvoie true si la liste était filtrée.
local function reset_filters(source_id)
    local changed = false
    local cur = get_filters(source_id)
    for _, f in ipairs(get_filter_defs(source_id) or {}) do
        if cur[f.key] ~= filter_default(f) then changed = true end
    end
    local Settings = require("sefirah_settings")
    local all = Settings:get("browse_filters") or {}
    for _, store in ipairs({ source_id, source_id .. ":search" }) do
        Browse._filters[store] = nil
        all[store] = nil
    end
    Settings:set("browse_filters", all)
    return changed
end

local function result_title()
    local meta      = ExtMgr.getMeta(Browse._source_id) or {}
    local is_search  = Browse._search ~= nil
    local xe = (not is_search) and ExtMgr.get(Browse._source_id) or nil
    if xe and xe.listTitle then return xe:listTitle() end

    if is_search then
        return (meta.name or Browse._source_id) .. "  —  "
            .. (Browse._search_mode == "author" and (T("auteur") .. " : ") or "")
            .. "\"" .. Browse._search .. "\""
    end

    -- Demandé (2026-09-15) : plus de récapitulatif des filtres à droite du nom
    -- de la source. Avec une source à plusieurs groupes de filtres (NovelFire :
    -- Genre · Tri · Statut · Pays), ce libellé mangeait toute la barre de titre
    -- et poussait les icônes loupe / filtre / ⋮ hors de l'écran. Le nom seul
    -- suffit : la sélection courante reste visible (cochée) dans l'écran de
    -- filtres lui-même.
    return meta.name or Browse._source_id
end

-- Ouvre l'écran de filtres : deux colonnes côte à côte (une par groupe, ex.
-- Catégorie / Période), sélection locale tant qu'on n'a pas touché
-- "Appliquer" (← annule sans rien changer).
local function show_filters_panel(source_id)
    local is_search = Browse._search ~= nil
    local defs = get_filter_defs(source_id, is_search)
    if not defs then return end
    local cur = get_filters(source_id, is_search)
    local term = Browse._search

    -- Les options (genres, tags...) peuvent avoir été relues sur le site :
    -- complète les groupes nouveaux et remet à leur défaut les sélections
    -- qui n'existent plus dans la liste.
    for _, f in ipairs(defs) do
        local found = false
        if f.multi then
            found = type(cur[f.key]) == "string"
        else
            for _, o in ipairs(f.options or {}) do
                if o.id == cur[f.key] then found = true break end
            end
        end
        if not found then cur[f.key] = filter_default(f) end
    end

    P.showFilterPanel(T("Filtrer"), defs, cur, function(work)
        for _, f in ipairs(defs) do
            cur[f.key] = work[f.key]
        end
        pcall(save_filters, source_id, is_search)
        Browse.fetchAndShow(source_id, 1, term)
    end, function()
        rebuild()
    end)
end

local function open_filters()
    local source_id = Browse._source_id
    if not get_filter_defs(source_id, Browse._search ~= nil) then return end
    local ext = ExtMgr.get(source_id)

    -- Extension qui sait lire ses filtres sur le site (genres, tags,
    -- statuts) : 1re ouverture = quelques requêtes, ensuite instantané.
    if ext and ext.loadFilters and not ext.filters_ready then
        Online.run(function()
            local loading = InfoMessage:new{ text = T("Chargement des filtres…") }
            UIManager:show(loading)
            UIManager:scheduleIn(0.1, function()
                pcall(ext.loadFilters, ext)
                UIManager:close(loading)
                show_filters_panel(source_id)
            end)
        end)
        return
    end
    show_filters_panel(source_id)
end

-- Combien de romans remplissent une page de parcours à l'écran, dans le mode d'affichage
-- *actuel* (grille de couvertures vs liste texte). Reflète exactement le calcul que les générateurs de lignes
-- ci-dessous utilisent, pour que la boucle de récupération tire exactement autant de pages source que ce que
-- l'écran peut réellement afficher — pas de page à moitié vide, pas de récupérations gaspillées.
-- Fixé à 2 rangées × P.GRID_COLS (3) = 6 romans par page en mode grille de couvertures,
-- indépendamment du nombre de rangées qui tiendraient autrement dans la hauteur de l'écran.

-- Couvertures en grille, sauf pour les sources marquées `listMode` (ex. AO3 :
-- une ligne de texte par roman).
local function covers_on(source_id)
    if source_id and (ExtMgr.getMeta(source_id) or {}).listMode then return false end
    return Settings:get("covers_browse") and true or false
end

-- Source à lignes « riches » (icône + titre + sous-titre, ex. AO3 avec le logo
-- à la place de la couverture) : lignes plus hautes, donc moins par page.
local function is_rich(source_id)
    return source_id and (ExtMgr.getMeta(source_id) or {}).richList and true or false
end

-- Hauteur de contenu des listes : celle de la barre « Page N » est réservée
-- quand l'indicateur de page est activé dans les réglages.
local function list_content_h()
    return P.pageIndicatorOn() and P.CONTENT_H_NAV or P.CONTENT_H
end

-- Mode liste avec miniatures : couvertures activées + réglage « Mode liste · Parcourir ».
-- Jamais pour les sources à lignes « riches » (elles ont déjà leur propre liste).
local function cover_list_on(source_id)
    return covers_on(source_id) and Settings:get("browse_list_mode") and not is_rich(source_id)
end

local function page_capacity(source_id)
    if is_rich(source_id) then
        return math.max(1, math.floor(list_content_h() / P.SOURCE_ROW_H))
    end
    if cover_list_on(source_id) then
        return math.max(1, math.floor(list_content_h() / P.LIST_COVER_ROW_H))
    end
    if covers_on(source_id) then
        return P.GRID_COLS * browse_grid_rows()
    else
        return math.max(1, math.floor(list_content_h() / P.ROW_H))
    end
end

local function result_nav(source_id, page)
    return {
        page        = page,
        show_visual = P.pageIndicatorOn() or nil,
        on_prev = page > 1 and function()
            Browse.fetchAndShow(source_id, page - 1, Browse._search)
        end or nil,
        on_next = function()
            Browse.fetchAndShow(source_id, page + 1, Browse._search)
        end,
    }
end

-- ── Rendu en liste texte (couvertures désactivées) ────────────────────────────

local function build_novel_list_rows()
    local source_id = Browse._source_id
    local novels    = Browse._novels
    local rows      = {}

    local rich = is_rich(source_id)
    local max_novel_rows = math.max(1, math.floor(list_content_h() / (rich and P.SOURCE_ROW_H or P.ROW_H)))

    if #novels == 0 then
        table.insert(rows, P.makeRow(T("Aucun résultat"), { dim = true, callback = function() end }))
    elseif rich then
        local icon = P.ICON_SORT:gsub("sort%.png$", "ao3_icon.png")
        for i = 1, math.min(#novels, max_novel_rows) do
            local novel = novels[i]
            table.insert(rows, P.makeSourceRow(novel.name or novel.title or "?", novel.subtitle or novel.author or "", {
                icon_file = icon,
                mandatory = novel.badge,
                callback  = function()
                    if Browse.on_novel_tap then Browse.on_novel_tap(source_id, novel) end
                end,
            }))
        end
    else
        for i = 1, math.min(#novels, max_novel_rows) do
            local novel = novels[i]
            table.insert(rows, P.makeRow(novel.name or novel.title or "?", {
                mandatory = novel.author or "",
                callback  = function()
                    if Browse.on_novel_tap then Browse.on_novel_tap(source_id, novel) end
                end,
            }))
        end
    end

    return rows, result_title(), result_nav(source_id, Browse._page)
end

-- ── Rendu en grille de couvertures (couvertures activées) ────────────────────

local function build_novel_grid_rows()
    free_covers()

    local source_id = Browse._source_id
    local novels     = Browse._novels

    if #novels == 0 then
        local rows = {}
        table.insert(rows, P.makeRow(T("Aucun résultat"), { dim = true, callback = function() end }))
        return rows, result_title(), nil
    end

    -- Espace dispo pour la grille, sans jamais toucher à P.CONTENT_H_NAV (donc jamais
    -- à P.TAB_H / la barre Bibliothèque / Parcourir / Sources en bas) — même logique de
    -- dernier recours que Bibliothèque (build_grid_rows dans library.lua).
    local BROWSE_GRID_ROWS = browse_grid_rows()
    local content_h = list_content_h()

    local function cell_and_need(cover_h)
        local cell_h = cover_h + P.GRID_TITLE_H + P.GRID_CELL_PAD
        return cell_h, BROWSE_GRID_ROWS * cell_h + P.GRID_BOTTOM_GAP
    end

    -- 1) Taille normale d'abord.
    local browse_cover_w      = P.GRID_COVER_DISP_W
    local browse_cover_h      = P.GRID_COVER_DISP_H
    local browse_cell_h, need = cell_and_need(browse_cover_h)

    -- Source « gridFill » (Anime-Sama) : les couvertures remplissent la hauteur libre
    -- au lieu de laisser du vide sous la grille. La grille de Parcourir n'a pas de
    -- barre ‹ N/M › visible (la zone de contenu fait donc P.CONTENT_H, pas
    -- P.CONTENT_H_NAV) : on dimensionne les 2 rangées pour qu'elles tiennent
    -- EXACTEMENT dans cet espace. Avant, la hauteur « normale » (trop grande) servait de
    -- plancher et la grille débordait, ce qui poussait la barre
    -- Bibliothèque / Parcourir / Sources / Paramètres vers le bas, hors de l'écran.
    local xe_grid = ExtMgr.get(source_id)
    local fill = xe_grid and xe_grid.gridFill
    if fill then
        browse_cover_w = P.GRID_COVER_W
        local avail = math.floor((P.CONTENT_H - P.GRID_BOTTOM_GAP) / BROWSE_GRID_ROWS)
            - P.GRID_TITLE_H - P.GRID_CELL_PAD
        browse_cover_h = math.max(1, math.min(avail, math.floor(browse_cover_w * 1.6)))
        browse_cell_h, need = cell_and_need(browse_cover_h)
    end

    -- 2) Dernier recours seulement : les 2 rangées à taille normale ne tiennent pas
    -- dans l'espace dispo → on réduit l'affichage de toutes les couvertures de la page.
    if need > content_h and not fill then
        -- Ajustement exact (comme la Bibliothèque) : fait tenir toutes les rangées choisies.
        browse_cover_w, browse_cover_h = fit_cover(browse_cover_w, browse_cover_h, BROWSE_GRID_ROWS, content_h)
        browse_cell_h  = cell_and_need(browse_cover_h)
    end

    local max_per_page   = P.GRID_COLS * BROWSE_GRID_ROWS
    local page_novels    = {}
    for i = 1, math.min(#novels, max_per_page) do
        table.insert(page_novels, novels[i])
    end

    local site = (ExtMgr.getMeta(source_id) or {}).site
    local items = {}
    for _, novel in ipairs(page_novels) do
        local path     = novel.path or novel.sourceUrl or ""
        local cover_bb = Covers.get(source_id, path, nil, nil, browse_cover_w, browse_cover_h)
        if cover_bb then table.insert(_cover_bbs, cover_bb) end

        table.insert(items, {
            title    = novel.name or novel.title or "?",
            cover_bb = cover_bb,
            cover_w  = browse_cover_w,
            cover_h  = browse_cover_h,
            cell_h   = browse_cell_h,
            callback = function()
                if Browse.on_novel_tap then Browse.on_novel_tap(source_id, novel) end
            end,
        })
    end

    local grid = P.makeCoverGrid(items, browse_cell_h * math.ceil(#page_novels / P.GRID_COLS))
    local rows = { grid }

    prefetch_missing_covers(source_id, page_novels)

    return rows, result_title(), result_nav(source_id, Browse._page)
end

-- ── Rendu en liste avec miniatures (mode liste, couvertures activées) ────────

local function build_novel_cover_list_rows()
    free_covers()

    local source_id = Browse._source_id
    local novels    = Browse._novels

    if #novels == 0 then
        local rows = {}
        table.insert(rows, P.makeRow(T("Aucun résultat"), { dim = true, callback = function() end }))
        return rows, result_title(), nil
    end

    local max_per_page = math.max(1, math.floor(list_content_h() / P.LIST_COVER_ROW_H))
    local page_novels  = {}
    for i = 1, math.min(#novels, max_per_page) do
        table.insert(page_novels, novels[i])
    end

    local cw, ch = P.listCoverSize()
    local rows = {}
    for _, novel in ipairs(page_novels) do
        local path     = novel.path or novel.sourceUrl or ""
        local cover_bb = Covers.get(source_id, path, nil, nil, cw, ch)
        if cover_bb then table.insert(_cover_bbs, cover_bb) end

        table.insert(rows, P.makeCoverListRow(novel.name or novel.title or "?", {
            cover_bb = cover_bb,
            subtitle = novel.author,
            callback = function()
                if Browse.on_novel_tap then Browse.on_novel_tap(source_id, novel) end
            end,
        }))
    end

    prefetch_missing_covers(source_id, page_novels)

    return rows, result_title(), result_nav(source_id, Browse._page)
end

-- ── Accueil d'une source (AO3) : menu instantané, rien n'est chargé ─────────

local function trunc(s, n)
    s = tostring(s or "")
    local count, i = 0, 1
    while i <= #s do
        local c = s:byte(i)
        local len = c < 0x80 and 1 or (c < 0xE0 and 2 or (c < 0xF0 and 3 or 4))
        count = count + 1
        if count > n then return s:sub(1, i - 1) .. "…" end
        i = i + len
    end
    return s
end

local function back_to_picker()
    Browse._state = "picker"
    rebuild()
end

-- Ouverture INSTANTANÉE : cache disque/mémoire, sinon liste hors ligne
-- embarquée. Aucune requête réseau ; « Actualiser » charge la liste complète.
function Browse.openFandoms()
    local ext = ExtMgr.get(Browse._source_id)
    if not ext or not ext.fandomList then return end
    local items = ext.cachedFandoms and ext:cachedFandoms()
    Browse._fandoms_fallback = (items == nil)
    Browse._fandom_items = items or ext:fallbackFandoms()
    Browse._fpage  = 1
    Browse._fandom_sub = false
    Browse._state  = "fandoms"
    rebuild()
end

function Browse.refreshFandoms()
    local ext = ExtMgr.get(Browse._source_id)
    if not ext or not ext.fandomList then return end
    Online.run(function()
        local loading = InfoMessage:new{ text = T("Chargement des fandoms…") }
        UIManager:show(loading)
        UIManager:scheduleIn(0.1, function()
            local ok, items, live = pcall(ext.fandomList, ext)
            UIManager:close(loading)
            if ok and items then
                Browse._fandoms_fallback = not live
                Browse._fandom_items = items
                Browse._fandom_sub = false
                Browse._fpage = 1
                Browse._state = "fandoms"
                rebuild()
            else
                UIManager:show(InfoMessage:new{ text = T("Erreur : ") .. tostring(items), timeout = 4 })
            end
        end)
    end)
end

local function search_fandom_prompt()
    local sid = Browse._source_id
    local ext = ExtMgr.get(sid)
    if not ext or not ext.searchFandoms then return end
    local dlg
    dlg = InputDialog:new{
        title      = T("Rechercher un fandom"),
        input_hint = T("Nom du fandom..."),
        buttons    = {{
            { text = T("Annuler"), callback = function() UIManager:close(dlg) end },
            {
                text             = T("Rechercher"),
                is_enter_default = true,
                callback         = function()
                    local term = dlg:getInputText()
                    UIManager:close(dlg)
                    if not term or term == "" then return end
                    Online.run(function()
                        local loading = InfoMessage:new{ text = T("Recherche…") }
                        UIManager:show(loading)
                        UIManager:scheduleIn(0.1, function()
                            local ok, items, err = pcall(ext.searchFandoms, ext, term)
                            UIManager:close(loading)
                            if ok and items then
                                local list = { { header = true, text = "« " .. term .. " »" } }
                                for _, it in ipairs(items) do list[#list + 1] = it end
                                Browse._fandom_items = list
                                Browse._fandom_sub = true
                                Browse._fpage = 1
                                rebuild()
                            else
                                UIManager:show(InfoMessage:new{
                                    text = (ok and err) or tostring(items), timeout = 4 })
                            end
                        end)
                    end)
                end,
            },
        }},
    }
    UIManager:show(dlg)
end

-- Case « All » : tous les fandoms d'une catégorie (réseau), avec une ligne de retour.
local function open_category_all(header)
    local ext = ExtMgr.get(Browse._source_id)
    if not ext or not ext.categoryFandoms then return end
    Online.run(function()
        local loading = InfoMessage:new{ text = T("Chargement de la liste complète… (la première fois, cela peut prendre une à deux minutes)") }
        UIManager:show(loading)
        UIManager:scheduleIn(0.1, function()
            local ok, items, err = pcall(ext.categoryFandoms, ext, header.href, header.text)
            UIManager:close(loading)
            if ok and items then
                local list = { { header = true, text = header.text .. " — " .. T("All") } }
                for _, it in ipairs(items) do list[#list + 1] = it end
                Browse._fandom_items = list
                Browse._fandom_sub = true
                Browse._fpage = 1
                rebuild()
            else
                UIManager:show(InfoMessage:new{ text = (ok and err) or tostring(items), timeout = 10 })
            end
        end)
    end)
end

-- Fandoms en cases (2 par rangée), regroupés par catégorie de média.
function Browse.build_fandom_rows()
    local sid = Browse._source_id
    local ext = ExtMgr.get(sid)
    local blocks = {}   -- { widget, h }
    local function add(w, h) blocks[#blocks + 1] = { w = w, h = h, header = false } return blocks[#blocks] end
    -- Barre de recherche de fandoms (la loupe du bandeau cherche, elle, des œuvres).
    add(P.makeSearchBar(T("Rechercher un fandom…"), search_fandom_prompt), P.SEARCH_BAR_BLOCK_H)
    -- Filtre de catégorie (Manga / Livres / Comics…) : seulement pour les sources qui le déclarent
    -- (FanFiction.Net) et jamais dans les sous-vues (résultats de recherche, case « All »).
    if ext and ext.homeSections and not Browse._fandom_sub then
        local cw, ch = P.makeChipBar(ext:homeSections(), ext:getHomeSection(), function(id)
            ext:setHomeSection(id)
            Browse.openFandoms()
        end)
        add(cw, ch)
    end
    if Browse._fandom_sub then
        add(P.makeRow("‹ " .. T("Fandoms"), { bold = true, callback = Browse.openFandoms }), P.ROW_H)
    elseif Browse._fandoms_fallback then
        add(P.makeRow(T("Charger la liste complète depuis AO3"), { bold = true, callback = Browse.refreshFandoms }), P.ROW_H)
    end
    local pending = {}
    local function flush()
        if #pending > 0 then add(P.makeTileRow(pending, 2), P.TILE_ROW_H); pending = {} end
    end
    -- Case « All » en fin de catégorie (sauf dans la vue « All » elle-même).
    local cur_header
    local function add_all_tile()
        if cur_header and not Browse._fandom_sub then
            local hd = cur_header
            pending[#pending + 1] = {
                title = T("All"), sub = "…",
                callback = function() open_category_all(hd) end,
            }
            if #pending == 2 then flush() end
        end
        cur_header = nil
    end
    for _, it in ipairs(Browse._fandom_items or {}) do
        if it.header then
            add_all_tile()
            flush()
            cur_header = it
            add(P.makeRow(trunc(it.text, 40), { dim = true, bold = true, callback = function() end }), P.ROW_H).header = true
        else
            local item = it
            pending[#pending + 1] = {
                title = item.name, sub = item.count,
                callback = function()
                    if ext and ext.setContext then ext:setContext(item.href, item.name) end
                    Browse._search = nil
                    Browse.fetchAndShow(sid, 1, nil)
                end,
            }
            if #pending == 2 then flush() end
        end
    end
    add_all_tile()
    flush()

    -- Pagination par hauteur cumulée ; un titre de catégorie n'est jamais seul en bas de page.
    local pages, cur, used = {}, {}, 0
    for i, b in ipairs(blocks) do
        local nxt = blocks[i + 1]
        local need = b.h + ((b.header and nxt) and nxt.h or 0)
        if #cur > 0 and used + need > P.CONTENT_H then
            pages[#pages + 1] = cur; cur, used = {}, 0
        end
        cur[#cur + 1] = b.w; used = used + b.h
    end
    if #cur > 0 then pages[#pages + 1] = cur end
    if #pages == 0 then pages[1] = {} end
    local max_pages = #pages
    Browse._fpage = math.min(math.max(Browse._fpage or 1, 1), max_pages)
    local nav = {
        page = Browse._fpage, max_pages = max_pages, show_visual = false, -- pas de barre ‹ N/M › : balayage gauche/droite
        on_prev = Browse._fpage > 1 and function() Browse._fpage = Browse._fpage - 1; rebuild() end or nil,
        on_next = Browse._fpage < max_pages and function() Browse._fpage = Browse._fpage + 1; rebuild() end or nil,
    }
    local actions = {
        on_search    = open_search,   -- loupe = recherche d'œuvres (comme /works/search)
        on_sort      = nil,   -- pas de filtre sur l'accueil ni sur la recherche de fandoms
        on_logo_tap  = back_to_picker,
        on_title_tap = back_to_picker,
    }
    return pages[Browse._fpage], T("Fandoms"), nav, actions
end

function Browse.build_rows()
    local rows, title, nav
    local actions = nil
    if Browse._state == "fandoms" then
        free_covers()
        rows, title, nav, actions = Browse.build_fandom_rows()
    elseif Browse._state == "list" then
        if cover_list_on(Browse._source_id) then
            rows, title, nav = build_novel_cover_list_rows()
        elseif covers_on(Browse._source_id) then
            rows, title, nav = build_novel_grid_rows()
        else
            free_covers()
            rows, title, nav = build_novel_list_rows()
        end
        -- Icône loupe (à côté de ⋮) au lieu d'une ligne "Rechercher" dans le contenu ;
        -- toucher le bandeau "Sefirah" en haut remplace la ligne "← Retour à la
        -- sélection de source".
        actions = {
            on_search   = open_search,
            -- Icône « filtre » : affichée si la source déclare des filtres pour ce
            -- contexte (popularFilters pour une liste, searchFilters pour une
            -- recherche d'œuvres — voir get_filter_defs). Jamais sur l'écran des fandoms.
            on_sort     = get_filter_defs(Browse._source_id, Browse._search ~= nil) and open_filters or nil,
            on_logo_tap = function()
                Browse._state = "picker"
                rebuild()
            end,
            -- Toucher le nom de l'extension ramène à son accueil, depuis n'importe
            -- quelle page de la liste ou depuis une recherche (page 1, sans terme).
            -- Source à fandoms (AO3) : son accueil est le menu des fandoms.
            on_title_tap = function()
                local x = ExtMgr.get(Browse._source_id)
                local filtered = reset_filters(Browse._source_id)
                if x and x.fandomList then
                    Browse._search = nil
                    Browse.openFandoms()
                elseif filtered or Browse._search or (Browse._page or 1) > 1 or #(Browse._novels or {}) == 0 then
                    Browse.fetchAndShow(Browse._source_id, 1, nil)
                end
            end,
        }
    elseif Browse._state == "global" and #Browse._gresults > 0 then
        free_covers()
        rows, title, nav = build_global_rows()
        local function back_to_picker()
            Browse._state = "picker"
            rebuild()
        end
        actions = {
            on_search    = Browse.globalSearchPrompt,
            -- Changer de langue relance la même recherche sur les nouvelles sources.
            on_lang      = function()
                LangFilter.show(function() Browse.globalSearch(Browse._gterm, Browse._gmode) end)
            end,
            on_logo_tap  = back_to_picker,
            on_title_tap = back_to_picker,
        }
    else
        free_covers()
        Browse._state = "picker"
        rows, title, nav, actions = build_source_picker_rows()
    end

    return rows, title, nav, actions
end

function Browse.fetchAndShow(source_id, page, search_term)
    local ext = ExtMgr.get(source_id)
    if not ext then
        UIManager:show(InfoMessage:new{
            text    = T("Extension non chargée : ") .. tostring(source_id),
            timeout = 3,
        })
        return
    end

    -- La page 1 est toujours le point d'entrée (nouvelle source, nouvelle recherche, ou « Retour à
    -- la sélection de source » → resélectionnée) — réinitialise le suivi des pages source pour que
    -- d'anciennes correspondances d'une session de parcours précédente ne puissent pas s'infiltrer.
    if page == 1 then
        Browse._page_start = { [1] = 1 }
        Browse._page_buffer = {}
    end
    -- Sans terme, pas de mode de recherche (retour à « Populaire »).
    if not search_term or search_term == "" then Browse._search_mode = nil end

    -- Pages déjà affichées : on les resert telles quelles (retour en arrière sans
    -- re-télécharger ni décaler les romans mis en réserve d'une page à l'autre).
    if page == 1 then Browse._page_cache = {} end
    local cached = page > 1 and Browse._page_cache and Browse._page_cache[page]
    if cached then
        _fetch_id = _fetch_id + 1
        _prefetch_token = _prefetch_token + 1
        Browse._state     = "list"
        Browse._source_id = source_id
        Browse._novels    = cached
        Browse._page      = page
        Browse._search    = (search_term and search_term ~= "") and search_term or nil
        rebuild()
        return
    end

    _fetch_id = _fetch_id + 1
    _prefetch_token = _prefetch_token + 1
    local my_id = _fetch_id

    Online.run(function()
        if my_id ~= _fetch_id then return end

        local loading = InfoMessage:new{ text = T("Chargement…") }
        UIManager:show(loading)

        UIManager:scheduleIn(0.1, function()
            if my_id ~= _fetch_id then
                UIManager:close(loading)
                return
            end

            -- Une page d’écran = exactement 6 romans en mode grille.
            -- Si la source renvoie 12/20 romans d’un coup, on conserve les
            -- romans restants pour la page suivante au lieu de les perdre.
            local capacity  = page_capacity(source_id)
            local src_page  = Browse._page_start[page] or 1
            local all_novels = Browse._page_buffer[page] or {}
            Browse._page_buffer[page] = nil
            -- Correctif : une source qui renvoie beaucoup de romans d'un coup (ex. 15 ou 24)
            -- en laissait plus que l'écran n'en affiche dans la réserve ; l'excédent était
            -- alors perdu (« les 3 derniers résultats n'apparaissent pas »). On le remet en
            -- réserve pour la page suivante.
            if #all_novels > capacity then
                local rest = {}
                for i = capacity + 1, #all_novels do rest[#rest + 1] = all_novels[i] end
                for i = #all_novels, capacity + 1, -1 do all_novels[i] = nil end
                Browse._page_buffer[page + 1] = rest
            end
            -- Anti-doublons : un site qui renvoie la même page au-delà de la dernière (ou qui répète
            -- un titre) faisait apparaître le même roman plusieurs fois. On retient ce qui est déjà
            -- affiché sur les pages précédentes et dans la réserve de cette page.
            local seen = {}
            for p = 1, page - 1 do Uniq.mark(seen, Browse._page_cache and Browse._page_cache[p]) end
            Uniq.mark(seen, all_novels)
            local err
            -- Distinct from `err` (a Lua error from pcall): this is a normal
            -- return value some extensions set (res.error) when they detect
            -- they were blocked (e.g. a Cloudflare challenge page) rather
            -- than genuinely finding zero novels — so "Aucun résultat" and
            -- "bloqué par le site" don't look identical to the user.
            local blocked_reason
            local fetches = 0
            -- Résolu une seule fois par appel : nil pour une source sans filtres
            -- déclarés (ext.popularFilters absent), sinon la sélection courante
            -- ({ [filter_key] = selected_option_id }, initialisée aux défauts).
            local is_search_fetch = search_term and search_term ~= ""
            local popular_filters = (not is_search_fetch) and get_filters(source_id) or nil
            local search_filters  = is_search_fetch and get_filters(source_id, true) or nil

            -- Enchaîne des pages côté source consécutives jusqu'à ce que l'écran soit plein
            -- (ou que la source soit épuisée / échoue).
            while #all_novels < capacity and fetches < MAX_SRC_FETCHES do
                fetches = fetches + 1
                local novels
                if search_term and search_term ~= "" then
                    local by_author = (Browse._search_mode == "author")
                    local ok, res
                    if by_author and ext.searchByAuthor then
                        ok, res = pcall(ext.searchByAuthor, ext, search_term, src_page, { filters = search_filters })
                    else
                        ok, res = pcall(ext.searchNovels, ext, search_term, src_page, { filters = search_filters })
                    end
                    if ok and res then
                        novels = res.novels or res
                        blocked_reason = blocked_reason or res.error
                        -- Source sans recherche par auteur dédiée : on garde les résultats
                        -- dont l'auteur correspond (si la source indique l'auteur dans ses listes).
                        if by_author and not ext.searchByAuthor and novels then
                            local has_author = false
                            for _, nv in ipairs(novels) do
                                if nv.author and nv.author ~= "" then has_author = true; break end
                            end
                            if has_author then
                                local kept = {}
                                for _, nv in ipairs(novels) do
                                    if match_score(nv.author or "", search_term) > 0 then kept[#kept + 1] = nv end
                                end
                                novels = kept
                            end
                        end
                    else
                        err = tostring(res)
                    end
                else
                    local ok, res = pcall(ext.popularNovels, ext, src_page, { filters = popular_filters })
                    if ok and res then
                        novels = res.novels or res
                        blocked_reason = blocked_reason or res.error
                    else
                        err = tostring(res)
                    end
                end

                if err then break end

                -- Une page ne contenant que des titres déjà vus = fin des résultats (traitée comme une page vide).
                if novels then novels = Uniq.fresh(novels, seen) end

                -- Filtre +18 : une page entièrement masquée n'est pas la fin des résultats, on passe à la suivante.
                local adult_removed = 0
                if novels then novels, adult_removed = Adult.filterDeep(ext, novels) end

                if novels and #novels == 0 and adult_removed > 0 then
                    src_page = src_page + 1
                else
                if not novels or #novels == 0 then
                    -- La page source n'existait pas vraiment / était vide —
                    -- ne pas la compter comme consommée, pour que retaper sur Suivant plus tard
                    -- réessaie depuis le même endroit au lieu de sauter en avant.
                    src_page = src_page - 1
                    break
                end

                local needed = capacity - #all_novels
                if #novels <= needed then
                    for _, n in ipairs(novels) do table.insert(all_novels, n) end
                    src_page = src_page + 1
                else
                    -- La source a fourni plus que ce que l’écran peut afficher.
                    -- On garde le surplus pour la prochaine page app.
                    for i = 1, needed do
                        table.insert(all_novels, novels[i])
                    end
                    local rest = {}
                    for i = needed + 1, #novels do
                        table.insert(rest, novels[i])
                    end
                    Browse._page_buffer[page + 1] = rest
                    src_page = src_page + 1
                    break
                end
                end  -- filtre +18
            end

            -- src_page pointe maintenant vers la première page source *non consommée* —
            -- c'est de là que la prochaine page app devrait partir.
            Browse._page_start[page + 1] = src_page

            UIManager:close(loading)

            if err then
                UIManager:show(InfoMessage:new{ text = T("Erreur : ") .. err, timeout = 4 })
                return
            end

            if #all_novels == 0 and blocked_reason then
                UIManager:show(InfoMessage:new{ text = blocked_reason, timeout = 5 })
            end

            Browse._state     = "list"
            Browse._source_id = source_id
            Browse._novels    = all_novels
            Browse._page      = page
            Browse._search    = (search_term and search_term ~= "") and search_term or nil
            Browse._page_cache = Browse._page_cache or {}
            if #all_novels > 0 then Browse._page_cache[page] = all_novels end
            rebuild()
        end)
    end)
end

-- Appelé quand la taille de la grille change : les pages en cache ne contiennent
-- plus le bon nombre de romans, on repart du sélecteur de source.
function Browse.resetPaging()
    Browse._page_cache  = {}
    Browse._page_start  = { [1] = 1 }
    Browse._page_buffer = {}
    Browse._page        = 1
    Browse._state       = "picker"
    Browse._search      = nil
    Browse._search_mode = nil
end

function Browse.close()
    free_covers()
end

return Browse
