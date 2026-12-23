-- Classement communautaire Sefirah MangaBall.
-- Les scores restent locaux hors ligne ; les XP en attente sont envoyés par lots
-- idempotents lorsque l'utilisateur ouvre le classement ou demande une actualisation.
-- Important : l'identifiant local n'est pas une preuve cryptographique d'identité.
local Settings = require("sefirah_settings")
local UIManager = require("ui/uimanager")
local InfoMessage = require("ui/widget/infomessage")
local InputDialog = require("ui/widget/inputdialog")
local P = require("ui.panel")
local T = require("core.i18n").T
local ok_json, JSON = pcall(require, "rapidjson")
if not ok_json then JSON = require("json") end
local ltn12 = require("ltn12")
local socket = require("socket")
local http = require("socket.http")
local https = require("ssl.https")
local Leaderboard = {}
local cache = { players = {}, works = {}, error = "Classement non chargé." }

local function msg(text, timeout)
    UIManager:show(InfoMessage:new{ text = tostring(text), timeout = timeout or 4 })
end
local function trim(s) local r = tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""); return r end
local function player_token()
    local token = Settings:get("leaderboard_player_token")
    if type(token) == "string" and token ~= "" then return token end
    math.randomseed(os.time() + math.floor((socket.gettime() or 0) * 1000) + 17)
    token = string.format("%08x%08x%08x%08x", math.random(0, 0x7fffffff), math.random(0, 0x7fffffff), math.random(0, 0x7fffffff), math.random(0, 0x7fffffff))
    Settings:set("leaderboard_player_token", token)
    return token
end
local function default_url()
    local ok, cfg = pcall(require, "community_config")
    local url = ok and type(cfg) == "table" and trim(cfg.url) or ""
    if url:find("REMPLACER", 1, true) then return "" end
    return url
end
local function base_url()
    local url = trim(Settings:get("leaderboard_url"))
    if url == "" then url = default_url() end
    return (url:gsub("/+$", ""))
end
local function player_id()
    local id = Settings:get("leaderboard_player_id")
    if type(id) == "string" and id ~= "" then return id end
    math.randomseed(os.time() + math.floor((socket.gettime() or 0) * 1000))
    id = string.format("p-%x-%04x%04x", os.time(), math.random(0, 65535), math.random(0, 65535))
    Settings:set("leaderboard_player_id", id)
    return id
end
local API_ERRORS = {
    username_taken     = "Ce pseudo est déjà pris par un autre joueur.",
    user_not_found     = "Aucun joueur avec ce pseudo.",
    cannot_friend_self = "Tu ne peux pas t'ajouter toi-même.",
    friend_limit       = "Limite d'amis atteinte (100).",
    request_limit      = "Trop de demandes en attente (30 maximum).",
    request_not_found  = "Cette demande n'existe plus.",
    query_too_short    = "Entre au moins 2 lettres.",
    daily_xp_limit     = "Limite d'XP atteinte pour le moment : la suite sera envoyée plus tard.",
    rate_limited       = "Trop de requêtes : réessaie dans une minute.",
    banned             = "Ce compte a été bloqué par le serveur.",
    not_found          = "Le serveur n'est pas à jour : redéploie worker.js pour activer les amis.",
}
local posts = 0   -- nombre de requêtes POST émises (sert à savoir si une synchro a vraiment envoyé quelque chose)
local function request(method, path, payload, root_override)
    if method == "POST" then posts = posts + 1 end
    local root = root_override or base_url()
    if root == "" then return nil, T("Configure d'abord l'URL du serveur.") end
    if not root:match("^https?://") then return nil, T("L'URL doit commencer par https:// ou http://.") end
    local body = payload and JSON.encode(payload) or nil
    local headers = { ["User-Agent"] = "Sefirah-MangaBall/1.0", ["Accept"] = "application/json" }
    if body then headers["Content-Type"] = "application/json"; headers["Content-Length"] = tostring(#body) end
    local url = root .. path
    local response = {}
    local req = url:match("^https://") and https or http
    local pok, ok, code, rh = pcall(req.request, {
        url = url, method = method, headers = headers,
        source = body and ltn12.source.string(body) or nil,
        sink = ltn12.sink.table(response), timeout = 6,
    })
    local raw
    if pok and ok and tonumber(code) and tonumber(code) >= 200 and tonumber(code) < 300 then
        raw = table.concat(response)
    elseif url:match("^https://") and (not pok or not tonumber(code)) then
        -- Le DNS de la liseuse ne résout pas le serveur (« host or service not known ») :
        -- repli par DNS-over-HTTPS (core/dnsbypass.lua), sans rien changer au Wi-Fi.
        local okb, Bypass = pcall(require, "core.dnsbypass")
        if okb and Bypass then
            local pb, b, bcode = pcall(Bypass.get, url, {
                method = method, body = body, headers = headers,
                timeout = 8, deadline = 25, max_bytes = 524288,
            })
            if pb and type(b) == "string" then raw = b
            else code = pb and bcode or code end
        end
    end
    if not raw then
        -- Le serveur a répondu, mais par une erreur connue : on affiche un message clair.
        if tonumber(code) and tonumber(code) >= 400 and #response > 0 then
            local dok, derr = pcall(JSON.decode, table.concat(response))
            if dok and type(derr) == "table" and type(derr.error) == "string" and API_ERRORS[derr.error] then
                return nil, T(API_ERRORS[derr.error]), derr.error
            end
        end
        return nil, T("Serveur inaccessible (%s).")
:format(tostring(code or rh or T("réseau")))
    end
    local success, decoded = pcall(JSON.decode, raw)
    if not success or type(decoded) ~= "table" then return nil, T("Réponse serveur invalide.") end
    return decoded
end

local function wifi_up()
    local ok, NetworkMgr = pcall(require, "ui/network/manager")
    if not ok or not NetworkMgr or not NetworkMgr.isConnected then return false end
    local okc, up = pcall(NetworkMgr.isConnected, NetworkMgr)
    return okc and up and true or false
end

-- ── Cache disque du classement ───────────────────────────────────────────────
-- Chaque actualisation RÉUSSIE enregistre le classement (général + hebdo) et les œuvres populaires
-- dans <réglages KOReader>/sefirah/leaderboard_cache.lua. Au démarrage, hors ligne, ou si le serveur
-- ne répond pas, on réaffiche la dernière copie (avec sa date) au lieu d'un écran vide.
-- Le cache est ignoré si l'URL du serveur a changé.
local STORE_MAX_PLAYERS = 50
local _store = { loaded = false, data = {} }

local function store_path()
    return require("datastorage"):getSettingsDir() .. "/sefirah/leaderboard_cache.lua"
end

local function store_load()
    if _store.loaded then return end
    _store.loaded = true
    pcall(function()
        local f = require("luasettings"):open(store_path())
        local d = f:readSetting("data")
        if type(d) == "table" then _store.data = d end
    end)
end

local function store_write()
    pcall(function()
        pcall(function() require("libs/libkoreader-lfs").mkdir(require("datastorage"):getSettingsDir() .. "/sefirah") end)
        local f = require("luasettings"):open(store_path())
        f:saveSetting("data", _store.data)
        f:flush()
    end)
end

-- Copie enregistrée pour cette URL de serveur, ou nil.
local function store_get(key)
    store_load()
    local d = _store.data
    if d.url ~= base_url() then return nil end
    local e = d[key]
    return type(e) == "table" and e or nil
end

local function store_put(key, entry)
    store_load()
    if _store.data.url ~= base_url() then _store.data = { url = base_url() } end
    _store.data[key] = entry
    store_write()
end

local function store_clear()
    _store.loaded, _store.data = true, {}
    store_write()
end

local function trimmed(list, n)
    local out = {}
    for i = 1, math.min(#list, n) do out[i] = list[i] end
    return out
end

-- Affiche la copie enregistrée de `period` si elle existe. Renvoie true si c'est le cas.
local function use_stored_board(period)
    local e = store_get(period)
    if not e or type(e.players) ~= "table" then return false end
    cache.players, cache.players_period = e.players, period
    cache.stale_at, cache.error = tonumber(e.at), nil
    cache.updated_at = tonumber(e.at)
    return true
end

-- Chargement initial (une seule fois) : dernière copie du classement général + œuvres populaires.
local _hydrated = false
local function hydrate()
    if _hydrated then return end
    _hydrated = true
    if #cache.players == 0 then use_stored_board(cache.period or "general") end
    local w = store_get("works")
    if w and type(w.list) == "table" and #cache.works == 0 then
        cache.works, cache.works_at = w.list, tonumber(w.at)
    end
end

local function progress_data()
    local d = Settings:get("community_progress")
    if type(d) ~= "table" then d = {} end
    return d
end
local function save_progress(d) Settings:set("community_progress", d) end

function Leaderboard.configure(key, title, callback)
    local dlg
    dlg = InputDialog:new{
        title = title,
        input = tostring(Settings:get(key) or ""),
        buttons = {{
            { text = T("Annuler"), callback = function() UIManager:close(dlg) end },
            { text = T("Enregistrer"), is_enter_default = true, callback = function()
                local value = trim(dlg:getInputText())
                UIManager:close(dlg)
                Settings:set(key, value)
                if callback then callback() end
            end },
        }},
    }
    UIManager:show(dlg)
    dlg:onShowKeyboard()
end

-- Ajoute localement une consultation d'œuvre ; l'envoi réseau se fait lors de l'actualisation,
-- jamais pendant l'ouverture d'une fiche (pour ne pas ralentir la navigation).
function Leaderboard.queueWork(work)
    if type(work) ~= "table" then return end
    if Settings:get("leaderboard_hide_works") == true then return end   -- « Masquer mes œuvres » : rien n'est partagé
    local title = trim(work.title or work.name)
    local source = trim(work.source or "inconnu")
    local work_id = trim(work.work_id or work.id or work.path)
    if title == "" or work_id == "" then return end
    local d = progress_data()
    d.pending_work_events = type(d.pending_work_events) == "table" and d.pending_work_events or {}
    local key = source .. "|" .. work_id
    local now = os.time()
    -- Évite de compter plusieurs fois la même fiche pendant 24 heures sur cet appareil.
    if d.last_work_seen and d.last_work_seen[key] and now - d.last_work_seen[key] < 86400 then return end
    d.last_work_seen = type(d.last_work_seen) == "table" and d.last_work_seen or {}
    d.last_work_seen[key] = now
    d.work_counter = (tonumber(d.work_counter) or 0) + 1
    local event_id = player_id() .. "-w-" .. tostring(d.work_counter)
    d.pending_work_events[#d.pending_work_events + 1] = {
        work_id = key, title = title, source = source,
        kind = tostring(work.kind or "other"), event_id = event_id, event_type = "open",
    }
    while #d.pending_work_events > 100 do table.remove(d.pending_work_events, 1) end
    save_progress(d)
end

-- Pseudo refusé par le serveur (déjà pris) : on remet le dernier pseudo accepté.
local function username_refused()
    local prev = trim(Settings:get("leaderboard_username_synced"))
    Settings:set("leaderboard_username", prev)
    if prev ~= "" then
        return T("Ce pseudo est déjà pris. Ton pseudo actuel « %s » est conservé."):format(prev)
    end
    return T("Ce pseudo est déjà pris. Choisis-en un autre.")
end

-- Le serveur ne change le pseudo d'un joueur que lorsqu'il reçoit un message : sans ceci, un nouveau
-- pseudo n'apparaissait au classement qu'après avoir gagné de l'XP en lisant. « leaderboard_username_synced »
-- garde le dernier pseudo effectivement envoyé.
local function avatar_state()
    local ok, Pdp = pcall(require, "ui.pdp")
    if not ok or not Pdp or not Pdp.syncState then return nil end
    local cur, synced = Pdp.syncState(), Settings:get("leaderboard_avatar_synced")
    if cur == "none" and synced == nil then return nil end        -- jamais de photo : rien à faire
    if tostring(cur) == tostring(synced) then return nil end      -- déjà à jour sur le serveur
    return cur, Pdp
end
local function creator_check_due() return Settings:get("leaderboard_creator_check") ~= os.date("%Y-%m-%d") end

-- Le serveur indique si ce compte est le créateur (badge « Créateur » automatique, cf. worker.js).
local function note_creator(res)
    if type(res) == "table" and type(res.creator) == "boolean" then
        Settings:set("leaderboard_is_creator", res.creator)
        Settings:set("leaderboard_creator_check", os.date("%Y-%m-%d"))
    end
end

-- Stats partagées avec les autres joueurs : toujours publiques (plus d'option privée).
local function stats_snapshot()
    local snap = { public = true, sig = "0" }
    local s = {}
    local okq, Q = pcall(function() return require("core.quests").getProgress() end)
    if okq and type(Q) == "table" then
        s.pages      = math.floor(tonumber(Q.pages) or 0)
        s.chapters   = math.floor(tonumber(Q.chapters) or 0)
        s.streak     = math.floor(tonumber(Q.streak) or 0)
        s.best_streak = math.floor(tonumber(Q.best_streak) or 0)
    end
    if Settings:get("wpm_enabled") ~= false then
        local okw, wv = pcall(function() return require("core.stats").wpm() end)
        if okw and type(wv) == "table" then s.wpm = wv.week or wv.total end
    end
    -- Lectures récentes (4 max : titre + chemin + couverture) pour la fiche de profil des autres joueurs.
    local recent_sig = ""
    if Settings:get("leaderboard_share_recent") ~= false then
        local okr, list = pcall(function() return require("core.history").profileList(4) end)
        if okr and type(list) == "table" and #list > 0 then
            s.recent = {}
            s.books_mode = require("core.history").profileMode()
            for _, n in ipairs(list) do
                local cover = type(n.cover) == "string" and #n.cover <= 400 and n.cover or nil
                s.recent[#s.recent + 1] = { title = tostring(n.title or ""):sub(1, 80),
                    source_id = tostring(n.source_id), path = tostring(n.path):sub(1, 300), cover = cover }
                recent_sig = recent_sig .. (s.books_mode or "") .. tostring(n.source_id) .. "|" .. tostring(n.path) .. ";"
            end
        end
    end
    snap.stats = s
    snap.sig = string.format("2:%d:%d:%d:%d:%s", s.pages or 0, s.chapters or 0, s.streak or 0, s.wpm or 0, recent_sig)
    return snap
end
-- À envoyer ? Oui si le réglage ou les chiffres ont changé (au plus toutes les 10 min pour les chiffres).
local function stats_due(snap)
    local synced = Settings:get("leaderboard_stats_synced")
    if synced == nil and not snap.public then return false end
    if tostring(synced) == snap.sig then return false end
    if snap.public and synced ~= nil and synced ~= "0"
       and os.time() - (tonumber(Settings:get("leaderboard_stats_sent_at")) or 0) < 600 then return false end
    return true
end

local function sync_profile()
    local username = trim(Settings:get("leaderboard_username"))
    if username == "" or base_url() == "" then return false end
    local name_ok = Settings:get("leaderboard_username_synced") == username
    local avatar_cur = avatar_state()
    local snap = stats_snapshot()
    local send_stats = stats_due(snap)
    -- Version du plugin : envoyée au serveur pour que les autres joueurs sachent si ta version est trop ancienne.
    local ver = tostring(_G.SEFIRAH_VERSION or "")
    local ver_due = ver ~= "" and Settings:get("leaderboard_version_synced") ~= ver
    if name_ok and not avatar_cur and not creator_check_due() and not send_stats and not ver_due then return true end
    local res, err, code = request("POST", "/api/profile", {
        player_id = player_id(), player_token = player_token(), username = username,
        plugin_version = ver_due and ver or nil,
    })
    if res and res.ok then
        Settings:set("leaderboard_username_synced", username)
        -- Marqué « envoyé » seulement si le serveur l'a bien enregistré (un ancien serveur l'ignore : on réessaiera).
        if ver_due and res.plugin_version == ver then Settings:set("leaderboard_version_synced", ver) end
        note_creator(res)
    elseif code == "username_taken" then return false, username_refused(), code
    else return false end   -- ancien serveur sans /api/profile, ou joueur encore inconnu : le prochain envoi d'XP renommera
    -- Photo de profil (envoi séparé : une photo refusée ne bloque pas le pseudo).
    local cur, Pdp = avatar_state()
    if cur then
        local payload = { player_id = player_id(), player_token = player_token(), username = username }
        if cur == "none" then payload.avatar_clear = true else payload.avatar = Pdp.exportSmall() end
        if cur == "none" or payload.avatar then
            local ares = request("POST", "/api/profile", payload)
            if ares and ares.ok then Settings:set("leaderboard_avatar_synced", cur) end
        end
    end
    -- Stats publiques (envoi séparé : un échec ne bloque ni le pseudo ni la photo).
    if send_stats then
        local payload = { player_id = player_id(), player_token = player_token(), username = username,
                          stats_public = snap.public }
        if snap.public then payload.stats = snap.stats end
        local sres = request("POST", "/api/profile", payload)
        if sres and sres.ok then
            Settings:set("leaderboard_stats_synced", snap.sig)
            Settings:set("leaderboard_stats_sent_at", os.time())
        end
    end
    return true
end

local function sync_work_events()
    if Settings:get("leaderboard_hide_works") == true then
        local d0 = progress_data()
        if type(d0.pending_work_events) == "table" and #d0.pending_work_events > 0 then
            d0.pending_work_events = {}
            save_progress(d0)
        end
        if Settings:get("leaderboard_works_forget_pending") then
            local res, err, code = request("POST", "/api/works/forget", {
                player_id = player_id(), player_token = player_token(),
                username = trim(Settings:get("leaderboard_username")),
            })
            if (res and res.ok) or code == "not_found" then Settings:set("leaderboard_works_forget_pending", false)
            else return false, err end
        end
        return true
    end
    local d = progress_data()
    d.pending_work_events = type(d.pending_work_events) == "table" and d.pending_work_events or {}
    local username = trim(Settings:get("leaderboard_username"))
    if username == "" then return false, T("Choisis d'abord un pseudo public.") end
    while #d.pending_work_events > 0 do
        local work = d.pending_work_events[1]
        local res, err, code = request("POST", "/api/works/event", {
            player_id = player_id(), player_token = player_token(), username = username,
            work_id = work.work_id, title = work.title, source = work.source,
            kind = work.kind, event_id = work.event_id, event_type = work.event_type,
        })
        if not res then
            if code == "username_taken" then return false, username_refused(), code end
            return false, err
        end
        table.remove(d.pending_work_events, 1)
        save_progress(d)
    end
    return true
end

-- Remise à zéro demandée par l'utilisateur : le serveur garde l'XP cumulée, donc il faut aussi la lui faire
-- oublier. Le drapeau reste posé jusqu'à ce que le serveur confirme (hors ligne : réessayé à la prochaine synchro).
function Leaderboard.resetRemote()
    if not Settings:get("leaderboard_reset_pending") then return true end
    local username = trim(Settings:get("leaderboard_username"))
    if username == "" or base_url() == "" then return true end   -- jamais inscrit : rien à effacer
    local res, err, code = request("POST", "/api/reset", {
        player_id = player_id(), player_token = player_token(), username = username,
    })
    if res and res.ok then
        Settings:set("leaderboard_reset_pending", false)
        cache.players = {}
        cache.stale_at, cache.players_period, cache.updated_at = nil, nil, nil
        store_clear()
        return true
    end
    if code == "not_found" then
        -- Ancien serveur sans /api/reset : on abandonne (sinon la synchro resterait bloquée) et on prévient.
        Settings:set("leaderboard_reset_pending", false)
        msg(T("Ton serveur n'est pas à jour : redéploie backend/worker.js pour effacer ton ancienne XP du classement."), 8)
        return true
    end
    return false, err
end

function Leaderboard.sync()
    local rok, rerr = Leaderboard.resetRemote()
    if not rok then return false, rerr end
    local d = progress_data()
    d.pending_xp = math.max(0, math.floor(tonumber(d.pending_xp) or 0))
    local username = trim(Settings:get("leaderboard_username"))
    if username == "" then return false, T("Choisis d'abord un pseudo public.") end
    if base_url() == "" then return false, T("Configure d'abord l'URL du serveur.") end
    local id = player_id()
    -- Les XP sont envoyées par lots de 5 000 maximum (les gros succès rapportent plus de 500 XP).
    while d.pending_xp > 0 do
        if not d.pending_batch_id then
            d.batch_counter = (tonumber(d.batch_counter) or 0) + 1
            d.pending_batch_xp = math.min(5000, d.pending_xp)
            d.pending_batch_id = id .. "-" .. tostring(d.batch_counter)
            save_progress(d)
        end
        local amount = math.min(5000, tonumber(d.pending_batch_xp) or 0)
        if amount <= 0 then d.pending_batch_id, d.pending_batch_xp = nil, nil; save_progress(d); break end
        local res, err, code = request("POST", "/api/xp", {
            player_id = id, player_token = player_token(), username = username, event_id = d.pending_batch_id,
            xp_delta = amount,
        })
        if not res then
            if code == "username_taken" then return false, username_refused(), code end
            return false, err
        end
        Settings:set("leaderboard_username_synced", username)   -- l'envoi d'XP met aussi le pseudo à jour
        note_creator(res)
        d.pending_xp = math.max(0, d.pending_xp - amount)
        d.pending_batch_id, d.pending_batch_xp = nil, nil
        save_progress(d)
    end
    return true
end

-- Télécharge le classement SANS rien envoyer.
local function fetch_board(period)
    local path = "/api/leaderboard?limit=35" .. (period == "weekly" and "&period=weekly" or "")
    local res, fetch_err = request("GET", path, nil)
    if not res then
        -- Hors ligne / serveur en panne : on garde (ou on recharge) la dernière copie enregistrée.
        if not (cache.players_period == period and #cache.players > 0) and not use_stored_board(period) then
            cache.error = fetch_err
        end
        return false, fetch_err
    end
    cache.players = type(res.players) == "table" and res.players or (type(res.leaderboard) == "table" and res.leaderboard or {})
    cache.players_period, cache.stale_at, cache.error = period, nil, nil
    cache.updated_at = os.time()   -- date de la dernière actualisation RÉUSSIE (affichée à l'écran)
    if period == "general" then
        local me = trim(Settings:get("leaderboard_username")):lower()
        for i, p in ipairs(cache.players) do
            if me ~= "" and tostring(p.username or ""):lower() == me then
                local rank, old = tonumber(p.rank) or i, tonumber(Settings:get("notif_rank"))
                if old and old ~= rank then
                    require("core.notifs").add{ text = (rank < old
                        and T("Tu montes au classement : %de → %de place")
                        or T("Tu descends au classement : %de → %de place")):format(old, rank) }
                end
                Settings:set("notif_rank", rank)
                break
            end
        end
    end
    if #cache.players > 0 then
        store_put(period, { players = trimmed(cache.players, STORE_MAX_PLAYERS), at = os.time() })
    end
    return true
end

-- Œuvres populaires : la liste change lentement, on ne la retélécharge qu'au plus toutes les 5 min
-- (sauf actualisation manuelle).
local function fetch_works(force)
    local now = os.time()
    if not force and cache.works_at and now - cache.works_at < 300 then return end
    local popular = request("GET", "/api/works/popular?period=week&limit=10", nil)
    if popular and type(popular.works) == "table" then
        cache.works, cache.works_at = popular.works, now
        if #cache.works > 0 then store_put("works", { list = cache.works, at = now }) end
    end
    -- Échec : on garde la liste déjà affichée / enregistrée (avant : vidée si actualisation forcée).
end

local function norm_period(period)
    period = period or cache.period or "general"
    return (period == "weekly") and "weekly" or "general"
end

-- Actualisation complète et bloquante (bouton « Actualiser », nouveau pseudo) : envoie d'abord, puis lit.
function Leaderboard.refresh(period)
    period = norm_period(period)
    cache.period = period
    local pok, _pres, perr, pcode = pcall(sync_profile)
    if pok and pcode == "username_taken" then return false, perr end
    local ok, err, code = Leaderboard.sync()
    if not ok and code == "username_taken" then return false, err end
    if not ok and (err == T("Configure d'abord l'URL du serveur.") or err == T("Choisis d'abord un pseudo public.")) then
        cache.players, cache.error = {}, err
        return false, err
    end
    local works_ok, works_err = sync_work_events()
    local fok, fetch_err = fetch_board(period)
    if not fok then return false, fetch_err end
    fetch_works(true)
    cache.last_try = os.time()
    if not works_ok and works_err then cache.sync_error = works_err end
    return true
end

-- Chemin RAPIDE (ouverture de l'onglet / changement de sous-onglet) : une seule requête avant l'affichage.
-- L'envoi des XP / stats / pseudo se fait ensuite, en arrière-plan (voir schedule_sync).
function Leaderboard.refreshFast(period)
    period = norm_period(period)
    cache.period = period
    if trim(Settings:get("leaderboard_username")) == "" then
        cache.players, cache.error = {}, T("Choisis d'abord un pseudo public.")
        return false, cache.error
    end
    if base_url() == "" then
        cache.players, cache.error = {}, T("Configure d'abord l'URL du serveur.")
        return false, cache.error
    end
    local ok, err = fetch_board(period)
    if not ok then return false, err end
    fetch_works(false)
    cache.last_try = os.time()
    return true
end

-- Envoi différé (APRÈS l'affichage du classement). Sans rien en attente, aucune requête n'est émise ;
-- si quelque chose a été envoyé, on relit le classement une fois pour afficher les chiffres à jour.
local function schedule_sync(period, redraw)
    if cache.syncing or not wifi_up() then return end
    cache.syncing = true
    UIManager:scheduleIn(0.5, function()
        local before = posts
        local pok, _a, perr, pcode = pcall(sync_profile)
        if pok and pcode == "username_taken" and perr then msg(perr, 6) end
        local sok, _b, serr, scode = pcall(Leaderboard.sync)
        if sok and scode == "username_taken" and serr then msg(serr, 6) end
        pcall(sync_work_events)
        if posts ~= before then
            pcall(fetch_board, period)
            pcall(fetch_works, false)
            cache.last_try = os.time()
            if redraw then pcall(redraw) end
        end
        cache.syncing = false
    end)
end

-- Accès lecture pour l'écran ui/progress.lua.
function Leaderboard.getState() hydrate(); return cache end
function Leaderboard.worksHidden() return Settings:get("leaderboard_hide_works") == true end
-- Paramètre « Masquer mes œuvres dans Populaires » : activé, mes consultations ne sont plus envoyées
-- et celles déjà envoyées sont effacées du serveur à la prochaine synchro.
function Leaderboard.setWorksHidden(on)
    Settings:set("leaderboard_hide_works", on and true or false)
    if on then Settings:set("leaderboard_works_forget_pending", true) end
end
function Leaderboard.selfId() return player_id() end
function Leaderboard.username() return trim(Settings:get("leaderboard_username")) end

-- ── Amis ────────────────────────────────────────────────────────────────────
-- Tous les appels sont bloquants (à lancer via core.online / une tâche différée).
cache.friends = { friends = {}, incoming = {}, outgoing = {}, loaded = false }

local function friend_call(path, extra)
    local username = trim(Settings:get("leaderboard_username"))
    if username == "" then return nil, T("Choisis d'abord un pseudo public.") end
    local payload = extra or {}
    payload.player_id, payload.player_token, payload.username = player_id(), player_token(), username
    local res, err, code = request("POST", path, payload)
    if not res and code == "username_taken" then return nil, username_refused(), code end
    return res, err, code
end

function Leaderboard.refreshFriends()
    local res, err = friend_call("/api/friends/list")
    if not res then cache.friends_error = err; return false, err end
    cache.friends = {
        friends = type(res.friends) == "table" and res.friends or {},
        incoming = type(res.incoming) == "table" and res.incoming or {},
        outgoing = type(res.outgoing) == "table" and res.outgoing or {},
        loaded = true,
    }
    cache.friends_error = nil
    -- Demandes envoyées qui sont devenues des amitiés.
    local sent = Settings:get("notif_outgoing") or {}
    for _, f in ipairs(cache.friends.friends) do
        if f.username and sent[f.username] then
            require("core.notifs").add{ key = "accepted:" .. f.username .. ":" .. sent[f.username],
                text = T("%s a accepté ta demande d'ami"):format(f.username) }
        end
    end
    local pending = {}
    for _, f in ipairs(cache.friends.outgoing) do
        if f.username then pending[f.username] = sent[f.username] or os.time() end
    end
    Settings:set("notif_outgoing", pending)
    for _, f in ipairs(cache.friends.incoming) do
        if f.username then
            require("core.notifs").add{
                key = "friend:" .. tostring(f.username),
                text = T("Demande d'ami de %s"):format(tostring(f.username)),
            }
        end
    end
    return true
end

-- Recherche par pseudo (début du pseudo, majuscules ignorées). Retourne la liste ou nil, erreur.
function Leaderboard.searchPlayers(q)
    local res, err = friend_call("/api/friends/search", { q = trim(q) })
    if not res then return nil, err end
    return type(res.players) == "table" and res.players or {}
end

function Leaderboard.friendRequest(name) return friend_call("/api/friends/request", { target = name }) end
function Leaderboard.friendRespond(name, accept) return friend_call("/api/friends/respond", { from = name, accept = accept and true or false }) end
function Leaderboard.friendRemove(name) return friend_call("/api/friends/remove", { target = name }) end

-- Actualisation non bloquante de la liste d'amis (ouverture de l'onglet) : hors ligne, on garde
-- ce qui est affiché.
function Leaderboard.refreshFriendsAsync(redraw)
    if cache.fbusy or not wifi_up() then return end
    cache.fbusy = true
    UIManager:scheduleIn(0.2, function()
        pcall(Leaderboard.refreshFriends)
        cache.fbusy = false
        if redraw then pcall(redraw) end
    end)
end


-- Actualisation automatique à l'ouverture de l'onglet (au plus une fois par 2 min, sans invite Wi-Fi :
-- hors ligne, on ne fait rien).
function Leaderboard.autoRefresh(redraw)
    if cache.busy then return end
    local now = os.time()
    if cache.last_try and now - cache.last_try < 120 then return end
    cache.last_try = now
    if not wifi_up() then return end
    cache.busy = true
    UIManager:scheduleIn(0.3, function()
        pcall(Leaderboard.refreshFast)
        cache.busy = false
        cache.last_try = os.time()
        if redraw then pcall(redraw) end
        schedule_sync(cache.period, redraw)
    end)
end

-- Actualisation non bloquante pour une période donnée (changement de sous-onglet) : hors ligne,
-- on garde simplement les données affichées.
function Leaderboard.refreshAsync(period, redraw)
    cache.period = (period == "weekly") and "weekly" or "general"
    if cache.players_period ~= cache.period then use_stored_board(cache.period) end
    if cache.busy or not wifi_up() then return end
    cache.busy = true
    UIManager:scheduleIn(0.2, function()
        pcall(Leaderboard.refreshFast, cache.period)
        cache.busy = false
        if redraw then pcall(redraw) end
        schedule_sync(cache.period, redraw)
    end)
end

-- Envoi discret des XP / consultations / pseudo en attente (appelé depuis la lecture, au changement de
-- chapitre) : au plus toutes les 5 min, seulement si le Wi-Fi est déjà connecté.
function Leaderboard.backgroundSync()
    if cache.bg_at and os.time() - cache.bg_at < 300 then return end
    local d = progress_data()
    local username = trim(Settings:get("leaderboard_username"))
    if username == "" or base_url() == "" then return end
    local pending = (tonumber(d.pending_xp) or 0) > 0 or #(d.pending_work_events or {}) > 0
        or Settings:get("leaderboard_username_synced") ~= username or avatar_state() ~= nil
    if not pending or not wifi_up() then return end
    cache.bg_at = os.time()
    UIManager:scheduleIn(2, function()
        pcall(sync_profile)
        pcall(Leaderboard.sync)
        pcall(sync_work_events)
    end)
end

function Leaderboard.makeRows(PANEL, redraw)
    hydrate()
    if redraw then Leaderboard.autoRefresh(redraw) end
    local rows = {}
    rows[#rows + 1] = PANEL.makeRow("CLASSEMENT COMMUNAUTAIRE", { bold = true, height = PANEL.ROW_H })
    rows[#rows + 1] = PANEL.makeRow("Pseudo : " .. (trim(Settings:get("leaderboard_username")) ~= "" and trim(Settings:get("leaderboard_username")) or "non configuré"), {
        trailing = "Modifier", callback = function()
            Leaderboard.configure("leaderboard_username", "Pseudo public", function()
                -- Nouveau pseudo : envoi immédiat au serveur puis rafraîchissement du classement.
                local okO, Online = pcall(require, "core.online")
                local function go()
                    local ok, err = Leaderboard.refresh()
                    if not ok then msg(err or "Actualisation impossible.") end
                    if redraw then redraw() end
                end
                if redraw then redraw() end
                if okO and Online and Online.run then Online.run(go) else go() end
            end)
        end,
    })
    local url = base_url()
    rows[#rows + 1] = PANEL.makeRow("Serveur : " .. (url ~= "" and url or "non configuré"), {
        trailing = "Modifier", callback = function()
            Leaderboard.configure("leaderboard_url", "URL de l'API (ex. https://mon-serveur.example)", redraw)
        end,
    })
    rows[#rows + 1] = PANEL.makeRow("Actualiser et synchroniser", { bold = true, mandatory = "↻", callback = function()
        -- Allume le Wi-Fi si besoin (invite de connexion de la liseuse), puis synchronise.
        local okO, Online = pcall(require, "core.online")
        local function go()
            local ok, err = Leaderboard.refresh()
            if not ok then msg(err or "Actualisation impossible.") end
            if redraw then redraw() end
        end
        if okO and Online and Online.run then Online.run(go) else go() end
    end })
    rows[#rows + 1] = PANEL.hairline()
    rows[#rows + 1] = PANEL.makeRow("RANG     JOUEUR / NIVEAU                         XP", { bold = true })
    if cache.error then
        rows[#rows + 1] = PANEL.makeRow(cache.error, { dim = true, height = PANEL.ROW_H + 12 })
        rows[#rows + 1] = PANEL.makeRow("Les XP gagnées hors ligne restent enregistrées sur cet appareil.", { dim = true, height = PANEL.ROW_H + 12 })
    elseif #cache.players == 0 then
        rows[#rows + 1] = PANEL.makeRow("Aucun joueur dans le classement pour le moment.", { dim = true })
    else
        for i, player in ipairs(cache.players) do
            if i > 35 then break end
            local name = tostring(player.username or player.pseudo or "Lecteur")
            local level = math.max(1, tonumber(player.level) or require("core.progression").level(player.xp))
            local xp = math.max(0, tonumber(player.xp) or 0)
            rows[#rows + 1] = PANEL.makeRow(string.format("%02d. %s  ·  Niv. %d", i, name, level), { trailing = tostring(xp) .. " XP", height = PANEL.ROW_H + 2 })
        end
    end
    rows[#rows + 1] = PANEL.hairline()
    rows[#rows + 1] = PANEL.makeRow("ŒUVRES POPULAIRES — 7 DERNIERS JOURS", { bold = true, height = PANEL.ROW_H })
    if #cache.works == 0 then
        rows[#rows + 1] = PANEL.makeRow("Pas encore de statistiques communautaires.", { dim = true, height = PANEL.ROW_H + 6 })
    else
        for i, work in ipairs(cache.works) do
            if i > 10 then break end
            local title = tostring(work.title or "Œuvre")
            local readers = tonumber(work.readers) or 0
            local activity = tonumber(work.activity) or 0
            rows[#rows + 1] = PANEL.makeRow(string.format("%02d. %s", i, title), { trailing = tostring(readers) .. " lecteurs", height = PANEL.ROW_H + 2 })
        end
    end
    rows[#rows + 1] = PANEL.hairline()
    rows[#rows + 1] = PANEL.makeRow("Les scores en attente : " .. tostring(progress_data().pending_xp or 0) .. " XP", { dim = true })
    rows[#rows + 1] = PANEL.makeRow("Consultations en attente : " .. tostring(#(progress_data().pending_work_events or {})), { dim = true })
    rows[#rows + 1] = PANEL.makeRow("Les données se synchronisent lors de l'actualisation avec un serveur configuré.", { dim = true, height = PANEL.ROW_H + 8 })
    return rows
end

-- Routes sociales distinctes de l'API du classement.
function Leaderboard.socialRequest(route, payload, root)
    local allowed = {
        ["feed/list"] = true, ["post/create"] = true, ["post/like"] = true,
        ["comment/list"] = true, ["comment/create"] = true,
        ["conversations/list"] = true, ["messages/list"] = true, ["messages/send"] = true,
    }
    route = tostring(route or "")
    if not allowed[route] then return nil, T("Route sociale inconnue.") end
    root = trim(root or ""):gsub("/+$", "")
    if not root:match("^https://[%w%.%-]+$") then
        return nil, T("Le serveur social doit être une URL HTTPS sans chemin.")
    end
    local username = trim(Settings:get("leaderboard_username"))
    if username == "" then return nil, T("Choisis d'abord un pseudo public.") end
    payload = type(payload) == "table" and payload or {}
    payload.player_id, payload.player_token, payload.username = player_id(), player_token(), username
    return request("POST", "/api/social/" .. route, payload, root)
end

return Leaderboard
