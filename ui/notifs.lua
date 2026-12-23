-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.

-- ui/notifs.lua — écran « Notifications » : cartes avec l'icône de l'extension, la plus récente en haut.

local Blitbuffer      = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device          = require("device")
local Font            = require("ui/font")
local FrameContainer  = require("ui/widget/container/framecontainer")
local Geom            = require("ui/geometry")
local GestureRange    = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan  = require("ui/widget/horizontalspan")
local ImageWidget     = require("ui/widget/imagewidget")
local InputContainer  = require("ui/widget/container/inputcontainer")
local LineWidget      = require("ui/widget/linewidget")
local TextBoxWidget   = require("ui/widget/textboxwidget")
local TextWidget      = require("ui/widget/textwidget")
local UIManager       = require("ui/uimanager")
local VerticalGroup   = require("ui/widget/verticalgroup")
local VerticalSpan    = require("ui/widget/verticalspan")
local lfs             = require("libs/libkoreader-lfs")
local Notifs          = require("core.notifs")
local P               = require("ui.panel")
local T               = require("core.i18n").T

local Screen = Device.screen
local ROOT = (debug.getinfo(1, "S").source:match("^@?(.*)/ui/[^/]+$")) or "."

local function sc(v) return Screen:scaleBySize(v) end

local function image(file, size)
    return ImageWidget:new{ file = file, width = size, height = size, scale_factor = 0, alpha = true }
end

local function text(str, size, color, bold)
    return TextWidget:new{ text = str, face = Font:getFace("cfont", size), bold = bold,
        fgcolor = color or Blitbuffer.COLOR_BLACK }
end

local function box(w, h, widget)
    return CenterContainer:new{ dimen = Geom:new{ w = w, h = h }, widget }
end

-- Source concernée par une notification (les anciennes mises à jour n'ont que la clé).
local function source_of(n)
    return n.source_id or (n.key and tostring(n.key):match("^src:([^:]+):"))
end

local function icon_of(n)
    local id = source_of(n)
    if id then
        local path = ROOT .. "/resources/sources/" .. tostring(id):lower() .. ".png"
        if lfs.attributes(path, "mode") == "file" then return path end
    end
    return ROOT .. "/resources/bell.png"   -- quêtes, amis… : pas d'extension
end

local Screen_ = InputContainer:extend{ covers_fullscreen = true, items = nil, page = 1, on_close = nil }

function Screen_:init()
    local W, H = Screen:getWidth(), Screen:getHeight()
    self.dimen = Geom:new{ x = 0, y = 0, w = W, h = H }
    if Device:hasKeys() then
        local g = Device.input.group
        self.key_events = {
            Close       = { { g.Back } },
            PageKeyNext = { { g.PgFwd  or { "RPgFwd",  "LPgFwd"  } } },
            PageKeyPrev = { { g.PgBack or { "RPgBack", "LPgBack" } } },
        }
    end
    if Device:isTouchDevice() then
        self.ges_events = { Swipe = { GestureRange:new{ ges = "swipe", range = self.dimen } } }
    end
    self:_build()
end

function Screen_:_row(n, w, h)
    local b = sc(1)
    local iw, ih = w - 2 * b, h - 2 * b
    local dot_w, icon_w, chev_w, gap = sc(28), sc(44), sc(26), sc(8)
    local when = text(os.date("%d/%m  %H:%M", n.time), 12)
    local date_w = when:getSize().w + gap
    local text_w = iw - dot_w - icon_w - date_w - chev_w - 2 * gap
    local label = TextBoxWidget:new{
        text = tostring(n.text), face = Font:getFace("cfont", 15), width = text_w,
        height = ih - sc(6), height_adjust = true, height_overflow_show_ellipsis = true,
    }
    local dot = n.was_unread and text("●", 12, Blitbuffer.COLOR_GRAY) or HorizontalSpan:new{ width = 0 }
    local frame = FrameContainer:new{
        bordersize = b, color = Blitbuffer.COLOR_LIGHT_GRAY, radius = sc(8), padding = 0, margin = 0,
        HorizontalGroup:new{
            align = "center",
            box(dot_w, ih, dot),
            box(icon_w, ih, image(icon_of(n), sc(32))),
            HorizontalSpan:new{ width = gap },
            box(text_w, ih, label),
            HorizontalSpan:new{ width = gap },
            box(date_w, ih, when),
            box(chev_w, ih, text("›", 22)),
        },
    }
    return P.wrapTappable(frame, function() self:_open(n) end)
end

function Screen_:_build()
    local W, H = self.dimen.w, self.dimen.h
    local margin, gap = sc(12), sc(6)
    local title_h, row_h, clear_h, foot_h = sc(68), sc(64), sc(52), sc(52)
    local line_h = sc(1)
    local body_h = H - title_h - 2 * line_h - clear_h - foot_h - 3 * gap
    local per_page = math.max(1, math.floor(body_h / (row_h + gap)))
    local pages = math.max(1, math.ceil(#self.items / per_page))
    self.page = math.max(1, math.min(self.page, pages))
    self.pages = pages

    local function line() return LineWidget:new{ dimen = Geom:new{ w = W, h = line_h },
        background = Blitbuffer.COLOR_LIGHT_GRAY } end

    local bell_w, close_w = sc(72), sc(68)
    local title = text(T("Notifications"), 22, nil, true)
    local title_w = W - bell_w - close_w - line_h
    local group = VerticalGroup:new{
        align = "center",
        HorizontalGroup:new{
            align = "center",
            box(bell_w, title_h, image(ROOT .. "/resources/bell_full.png", sc(32))),
            box(title_w, title_h, HorizontalGroup:new{ title,
                HorizontalSpan:new{ width = math.max(0, title_w - title:getSize().w) } }),
            LineWidget:new{ dimen = Geom:new{ w = line_h, h = sc(36) }, background = Blitbuffer.COLOR_LIGHT_GRAY },
            P.wrapTappable(box(close_w, title_h, text("✕", 22)), function() self:onClose() end),
        },
        line(),
        VerticalSpan:new{ width = gap },
    }

    local used = 0
    if #self.items == 0 then
        group[#group + 1] = box(W, row_h, text(T("Aucune notification pour l'instant."), 16))
        used = row_h
    end
    for i = (self.page - 1) * per_page + 1, math.min(#self.items, self.page * per_page) do
        group[#group + 1] = self:_row(self.items[i], W - 2 * margin, row_h)
        group[#group + 1] = VerticalSpan:new{ width = gap }
        used = used + row_h + gap
    end
    group[#group + 1] = VerticalSpan:new{ width = math.max(0, body_h - used) + gap }

    local clear = FrameContainer:new{
        bordersize = sc(1), color = Blitbuffer.COLOR_GRAY, radius = sc(8), padding = 0, margin = 0,
        background = Blitbuffer.COLOR_LIGHT_GRAY,
        box(W - 2 * margin - sc(2), clear_h - sc(2), HorizontalGroup:new{
            align = "center",
            image(ROOT .. "/resources/trash.png", sc(24)),
            HorizontalSpan:new{ width = sc(14) },
            text(T("Tout effacer"), 15, nil, true),
        }),
    }
    group[#group + 1] = P.wrapTappable(clear, function()
        Notifs.clear()
        self.items = {}
        self:_refresh()
    end)
    group[#group + 1] = VerticalSpan:new{ width = gap }
    group[#group + 1] = line()

    local cell = math.floor(W / 7)
    local function nav(glyph, target)
        local on = target >= 1 and target <= pages and target ~= self.page
        local w = box(cell, foot_h, text(glyph, 24, on and Blitbuffer.COLOR_BLACK or Blitbuffer.COLOR_GRAY))
        return P.wrapTappable(w, function() self:_goto(target) end)
    end
    group[#group + 1] = HorizontalGroup:new{
        align = "center",
        nav("«", 1),
        nav("‹", self.page - 1),
        box(W - 4 * cell, foot_h, text(string.format(T("Page %d de %d"), self.page, pages), 15, nil, true)),
        nav("›", self.page + 1),
        nav("»", pages),
    }

    self[1] = FrameContainer:new{
        bordersize = 0, padding = 0, margin = 0, background = Blitbuffer.COLOR_WHITE,
        width = W, height = H, group,
    }
end

function Screen_:_refresh()
    self:_build()
    UIManager:setDirty(self, function() return "ui", self.dimen end)
end

function Screen_:_goto(page)
    if page < 1 or page > self.pages or page == self.page then return end
    self.page = page
    self:_refresh()
end

function Screen_:_open(n)
    if n.path and n.source_id and _G.sefirah_open_novel then
        UIManager:close(self)
        _G.sefirah_open_novel(n.source_id, n.path)
    elseif source_of(n) then
        UIManager:close(self)
        -- Mise à jour : Parcourir, sur la page de l'extension. Le reste : onglet Sources.
        local update = tostring(n.key or ""):match("^src:")
        if update and require("ui.browse").focusSource(source_of(n)) then
            require("ui.main_widget").show("browse")
        else
            require("ui.main_widget").show("sources")
        end
    end
end

function Screen_:onSwipe(_, ges)
    if ges.direction == "west" then self:_goto(self.page + 1)
    elseif ges.direction == "east" then self:_goto(self.page - 1) end
    return true
end
function Screen_:onPageKeyNext() self:_goto(self.page + 1); return true end
function Screen_:onPageKeyPrev() self:_goto(self.page - 1); return true end

function Screen_:onClose()
    UIManager:close(self)
    if self.on_close then self.on_close() end
    return true
end
function Screen_:onShow()
    UIManager:setDirty(self, function() return "ui", self.dimen end)
end
function Screen_:onCloseWidget()
    UIManager:setDirty(nil, function() return "ui", self.dimen end)
end

local UI = {}

-- on_close : redessine l'onglet pour retirer le point de la cloche.
function UI.show(on_close)
    local items = {}
    for _, n in ipairs(Notifs.list()) do
        items[#items + 1] = { text = n.text, key = n.key, source_id = n.source_id, path = n.path,
            time = n.time, was_unread = n.unread }
    end
    Notifs.markAllRead()
    UIManager:show(Screen_:new{ items = items, on_close = on_close })
end

return UI
