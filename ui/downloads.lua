-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.

-- ui/downloads.lua — écran « File de téléchargement » (core/dlqueue.lua).
-- Une carte par tâche (source, titre, chapitres, barre de progression, état, %),
-- onglets Novels / Manga, pagination par glissement. Toucher une carte ouvre ses actions
-- (pause, passer en premier, réessayer, annuler). Le « ⋮ » du titre : tout mettre en pause, vider les terminés.
local T = require("core.i18n").T

local Blitbuffer        = require("ffi/blitbuffer")
local ButtonDialogTitle = require("ui/widget/buttondialogtitle")
local CenterContainer   = require("ui/widget/container/centercontainer")
local Device            = require("device")
local Font              = require("ui/font")
local FrameContainer    = require("ui/widget/container/framecontainer")
local Geom              = require("ui/geometry")
local HorizontalGroup   = require("ui/widget/horizontalgroup")
local HorizontalSpan    = require("ui/widget/horizontalspan")
local ProgressWidget    = require("ui/widget/progresswidget")
local TextWidget        = require("ui/widget/textwidget")
local UIManager         = require("ui/uimanager")
local VerticalGroup     = require("ui/widget/verticalgroup")
local VerticalSpan      = require("ui/widget/verticalspan")
local P                 = require("ui.panel")
local Settings          = require("sefirah_settings")

local Screen = Device.screen

local Downloads = {}

local _panel   = nil     -- FullScreenPanel affiché
local _menu    = nil     -- dialogue d'actions d'une tâche (ou menu ⋮)
local _tab     = "novel" -- onglet actif : "novel" | "manga"
local _page    = 1
local _focus_id = nil    -- tâche à montrer à l'ouverture (la dernière ajoutée)
local _refresh_pending = false

local CARD_H   = Screen:scaleBySize(128)
local GAP      = Screen:scaleBySize(10)
local PAD      = Screen:scaleBySize(10)
local RADIUS   = Screen:scaleBySize(8)

local render   -- défini plus bas

-- ── Utilitaires ─────────────────────────────────────────────────────────────

local function state_label(code)
    if code == "running" then return T("en cours") end
    if code == "queued"  then return T("en attente") end
    if code == "paused"  then return T("en pause") end
    if code == "waiting" then return T("attente du réseau") end
    if code == "stalled" then return T("site injoignable, nouvel essai bientôt") end
    if code == "done"    then return T("terminé") end
    if code == "failed"  then return T("bloqué") end
    return ""
end

local function source_name(j)
    local name
    pcall(function()
        local m = require("core.extmgr").getMeta(j.source_id)
        name = m and m.name
    end)
    name = (name and name ~= "") and name or tostring(j.source_id or "")
    if j.kind == "auto" then name = name .. " · " .. T("Lecture") end
    return name
end

local function job_title(j)
    return tostring(j.novel_name or j.novel_path or "")
end

local function close_menu()
    if _menu then UIManager:close(_menu); _menu = nil end
end

local function cleanup()
    close_menu()
    _panel = nil
    _refresh_pending = false
    pcall(function() require("core.dlqueue").setListener("downloads_ui", nil) end)
end

local function close_all()
    local p = _panel
    if p then UIManager:close(p) end
    cleanup()
end

-- ── Carte d'une tâche ───────────────────────────────────────────────────────

local function make_card(Dlq, j, on_tap)
    local code  = Dlq.stateOf(j)
    local total = tonumber(j.total) or 0
    local done  = tonumber(j.done) or 0
    local ratio = total > 0 and math.min(1, done / total) or 0
    local pct   = math.floor(ratio * 100)

    local card_w  = P.W - 2 * P.MARGIN
    local border  = math.max(1, Screen:scaleBySize(1))
    local inner_w = card_w - 2 * PAD - 2 * border
    local menu_w  = Screen:scaleBySize(28)
    local text_w  = inner_w - menu_w

    local f_src   = Font:getFace("cfont", 13)
    local f_title = Font:getFace("cfont", 17)
    local f_small = Font:getFace("cfont", 14)

    local src = TextWidget:new{ text = source_name(j), face = f_src, bold = true,
        fgcolor = Blitbuffer.COLOR_DARK_GRAY, max_width = text_w }
    local title = TextWidget:new{ text = job_title(j), face = f_title, bold = true,
        fgcolor = Blitbuffer.COLOR_BLACK, max_width = text_w }
    local count_txt = string.format("%d/%d %s", done, total, T("chapitres"))
    if (j.failed or 0) > 0 then
        count_txt = count_txt .. string.format(" · %d %s", j.failed, T("échec(s)"))
    end
    local count = TextWidget:new{ text = count_txt, face = f_small,
        fgcolor = Blitbuffer.COLOR_DARK_GRAY, max_width = text_w }

    local dots = TextWidget:new{ text = "⋮", face = Font:getFace("cfont", 24), bold = true,
        fgcolor = Blitbuffer.COLOR_BLACK }
    local head = HorizontalGroup:new{
        align = "top",
        VerticalGroup:new{ align = "left", src, title, count },
        HorizontalSpan:new{ width = math.max(0, text_w - math.max(src:getSize().w, title:getSize().w, count:getSize().w)) },
        CenterContainer:new{ dimen = Geom:new{ w = menu_w, h = title:getSize().h * 2 }, dots },
    }

    local bar = ProgressWidget:new{
        width = inner_w, height = Screen:scaleBySize(8),
        percentage = ratio,
        margin_h = 0, margin_v = 0,
        radius = Screen:scaleBySize(4),
        bordersize = math.max(1, Screen:scaleBySize(1)),
        bordercolor = Blitbuffer.COLOR_DARK_GRAY,
        bgcolor = Blitbuffer.COLOR_WHITE,
        fillcolor = (code == "failed") and Blitbuffer.COLOR_GRAY or Blitbuffer.COLOR_BLACK,
        tick_width = 0, ticks = nil, last = nil,
    }

    local state = TextWidget:new{ text = state_label(code), face = f_small,
        fgcolor = (code == "failed" or code == "stalled") and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_DARK_GRAY,
        bold = (code == "failed" or code == "stalled"), max_width = inner_w - Screen:scaleBySize(70) }
    local pct_w = TextWidget:new{ text = pct .. "%", face = f_small, bold = true, fgcolor = Blitbuffer.COLOR_BLACK }
    local foot = HorizontalGroup:new{
        state,
        HorizontalSpan:new{ width = math.max(0, inner_w - state:getSize().w - pct_w:getSize().w) },
        pct_w,
    }

    local body = VerticalGroup:new{
        align = "left",
        head,
        VerticalSpan:new{ width = Screen:scaleBySize(6) },
        bar,
        VerticalSpan:new{ width = Screen:scaleBySize(4) },
        foot,
    }

    local frame = FrameContainer:new{
        bordersize = border, color = Blitbuffer.COLOR_GRAY, radius = RADIUS,
        padding = PAD, background = Blitbuffer.COLOR_WHITE,
        width = card_w, height = CARD_H,
        body,
    }
    return P.wrapTappable(frame, on_tap)
end

-- ── Actions d'une tâche ─────────────────────────────────────────────────────

local function job_menu(j)
    local Dlq = require("core.dlqueue")
    close_menu()
    local code = Dlq.stateOf(j)
    local rows = {}
    local function act(fn)
        return function()
            close_menu()
            fn()
            render()
        end
    end

    if code ~= "done" then
        if j.paused then
            rows[#rows + 1] = {{ text = T("Reprendre"), callback = act(function() Dlq.pauseJob(j.id, false) end) }}
        else
            rows[#rows + 1] = {{ text = T("Mettre en pause"), callback = act(function() Dlq.pauseJob(j.id, true) end) }}
        end
        rows[#rows + 1] = {{ text = T("Passer en premier"), callback = act(function() Dlq.moveFirst(j.id) end) }}
    end
    if code == "failed" or code == "stalled" or code == "waiting" then
        rows[#rows + 1] = {{ text = T("Réessayer maintenant"), callback = act(function() Dlq.retryJob(j.id) end) }}
    end
    rows[#rows + 1] = {{ text = code == "done" and T("Retirer de la liste") or T("Annuler le téléchargement"),
        callback = act(function() Dlq.cancelJob(j.id) end) }}
    rows[#rows + 1] = {{ text = T("Retour"), callback = close_menu }}

    _menu = ButtonDialogTitle:new{ title = job_title(j), buttons = rows }
    UIManager:show(_menu)
end

-- ── Réglages de téléchargement (menu ⋮ › Réglages) ──────────────────────────

local AHEAD_STEPS = { 0, 1, 3, 5, 10 }   -- chapitres d'avance (0 = désactivé)

local function on_off(key)
    return Settings:get(key) and T("ACTIVÉ") or T("DÉSACTIVÉ")
end

local function ahead_label()
    local n = tonumber(Settings:get("dl_ahead")) or 3
    if n <= 0 then return T("DÉSACTIVÉ") end
    return string.format("%d %s", n, T("chapitre(s)"))
end

-- Chaque bascule rouvre le dialogue pour que les libellés restent à jour.
local function settings_menu()
    close_menu()
    local function row(text, fn)
        return {{ text = text, callback = function() fn(); settings_menu() end }}
    end
    local rows = {
        row(T("Télécharger d'avance en lisant : ") .. ahead_label(), function()
            local cur = tonumber(Settings:get("dl_ahead")) or 3
            local nxt = AHEAD_STEPS[1]
            for i, v in ipairs(AHEAD_STEPS) do
                if v == cur then nxt = AHEAD_STEPS[i % #AHEAD_STEPS + 1]; break end
            end
            Settings:set("dl_ahead", nxt)
        end),
        row(T("Reprise automatique : ") .. on_off("dl_autoresume"), function() Settings:toggle("dl_autoresume") end),
        row(T("Notifications de progression : ") .. on_off("dl_notify"), function() Settings:toggle("dl_notify") end),
        {{ text = T("Fermer"), callback = close_menu }},
    }
    _menu = ButtonDialogTitle:new{ title = T("Réglages de téléchargement"), buttons = rows }
    UIManager:show(_menu)
end

-- Menu « ⋮ » de la barre de titre.
local function global_menu()
    local Dlq = require("core.dlqueue")
    close_menu()
    local paused = Dlq.isPaused()
    local function act(fn)
        return function()
            close_menu()
            fn()
            render()
        end
    end
    local rows = {
        {{ text = paused and T("Reprendre tout") or T("Tout mettre en pause"),
           callback = act(function() if paused then Dlq.resumeAll() else Dlq.pauseAll() end end) }},
        {{ text = T("Vider les terminés"), callback = act(function() Dlq.clearDone() end) }},
        {{ text = T("Réglages"), callback = settings_menu }},
        {{ text = T("Actualiser"), callback = act(function() end) }},
        {{ text = T("Fermer"), callback = function() close_menu(); close_all() end }},
    }
    _menu = ButtonDialogTitle:new{ title = T("File de téléchargement"), buttons = rows }
    UIManager:show(_menu)
end

local function switch_tab(id)
    _tab, _page = id, 1
    render()
end

local function title_text(Dlq)
    local title = T("File de téléchargement")
    if Dlq.isPaused() then title = title .. " · " .. T("en pause") end
    return title
end

-- ── Construction de l'écran ─────────────────────────────────────────────────

local function build()
    local Dlq = require("core.dlqueue")
    local all = Dlq.jobs()
    local lists = { novel = {}, manga = {} }
    for _, j in ipairs(all) do
        local key = j.is_manga and "manga" or "novel"
        lists[key][#lists[key] + 1] = j
    end
    local jobs = lists[_tab] or {}

    local tabs = {
        { id = "novel",    label = string.format("Novels (%d)", #lists.novel) },
        { id = "manga",    label = string.format("Manga (%d)", #lists.manga) },
    }

    -- Pagination : on laisse la place à la barre ‹ N/M › seulement s'il y a plus d'une page.
    local unit = CARD_H + GAP
    local per_page_full = math.max(1, math.floor((P.CUSTOM_CONTENT_H - GAP) / unit))
    local per_page_nav  = math.max(1, math.floor((P.CUSTOM_CONTENT_H_NAV - GAP) / unit))
    local per_page, with_nav = per_page_full, false
    if #jobs > per_page_full then per_page, with_nav = per_page_nav, true end
    local max_pages = math.max(1, math.ceil(#jobs / per_page))
    -- À l'ouverture : va directement à la page qui contient le dernier téléchargement.
    if _focus_id then
        for i, jb in ipairs(jobs) do
            if jb.id == _focus_id then _page = math.ceil(i / per_page); break end
        end
        _focus_id = nil
    end
    if _page > max_pages then _page = max_pages end
    if _page < 1 then _page = 1 end

    local rows = {}
    local first = (_page - 1) * per_page + 1
    local last  = math.min(#jobs, first + per_page - 1)
    for i = first, last do
        local job = jobs[i]
        rows[#rows + 1] = VerticalSpan:new{ width = GAP }
        rows[#rows + 1] = HorizontalGroup:new{
            HorizontalSpan:new{ width = P.MARGIN },
            make_card(Dlq, job, function() job_menu(job) end),
        }
    end
    if #jobs == 0 then
        local msg = TextWidget:new{ text = T("Aucun téléchargement en cours."), face = Font:getFace("cfont", 18),
            fgcolor = Blitbuffer.COLOR_DARK_GRAY }
        rows[#rows + 1] = CenterContainer:new{
            dimen = Geom:new{ w = P.W, h = Screen:scaleBySize(160) }, msg }
    end

    local function goto_page(n)
        _page = math.max(1, math.min(max_pages, n))
        render()
    end
    local nav = {
        page = _page, max_pages = max_pages,
        on_prev  = _page > 1 and function() goto_page(_page - 1) end or nil,
        on_next  = _page < max_pages and function() goto_page(_page + 1) end or nil,
        on_first = _page > 1 and function() goto_page(1) end or nil,
        on_last  = _page < max_pages and function() goto_page(max_pages) end or nil,
        on_jump  = goto_page,
        hide_visual = not with_nav,
    }

    local title = title_text(Dlq)

    local content_h = with_nav and P.CUSTOM_CONTENT_H_NAV or P.CUSTOM_CONTENT_H
    local children = {
        P.makeTitleBar(title, close_all, nil, global_menu),
        P.hairline(),
        P.contentFrame(rows, math.max(P.ROW_H, content_h)),
        with_nav and P.makeNavBar(nav) or P.spacer(0),
        P.makeCustomTabBar(tabs, _tab, switch_tab),
    }
    return VerticalGroup:new{ align = "left", table.unpack(children) }, nav
end

render = function()
    local body, nav = build()
    if _panel then
        _panel:swapBody(body, cleanup, true, nav)
    else
        _panel = P.showFreePanel(body, cleanup, false)
        _panel.nav = nav
    end
end

-- Rafraîchissement automatique quand la file bouge (au plus toutes les 4 s, sans toucher à un dialogue ouvert).
local function on_queue_event(ev)
    if not _panel or _refresh_pending then return end
    if ev ~= "progress" and ev ~= "state" and ev ~= "job_done" and ev ~= "enqueued" then return end
    _refresh_pending = true
    UIManager:scheduleIn(4, function()
        _refresh_pending = false
        if _panel and not _menu then pcall(render) end
    end)
end

function Downloads.show()
    local Dlq = require("core.dlqueue")
    if _panel then UIManager:close(_panel); _panel = nil end
    close_menu()
    _page = 1
    -- Onglet d'ouverture = celui du dernier téléchargement lancé (les « Lecture · » d'avance
    -- passent après les téléchargements manuels).
    local latest, latest_auto
    for _, j in ipairs(Dlq.jobs()) do
        local id = tonumber(j.id) or 0
        if j.kind == "auto" then
            if not latest_auto or id >= (tonumber(latest_auto.id) or 0) then latest_auto = j end
        elseif not latest or id >= (tonumber(latest.id) or 0) then
            latest = j
        end
    end
    latest = latest or latest_auto
    if latest then
        _tab, _focus_id = (latest.is_manga and "manga" or "novel"), latest.id
    else
        _tab, _focus_id = "novel", nil
    end
    pcall(function() Dlq.setListener("downloads_ui", on_queue_event) end)
    render()
end

return Downloads