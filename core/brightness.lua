-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.

-- core/brightness.lua — luminosité et température de couleur de l'éclairage en glissant
-- le long d'un bord de l'écran (comme KOReader/Kobo, mais dans les lecteurs de Sefirah) :
--   bord GAUCHE : vers le haut = plus lumineux, vers le bas = moins lumineux
--   bord DROIT  : vers le haut = plus chaud (jaune), vers le bas = plus froid (blanc)
--                 (liseuse sans éclairage réglable en couleur : le bord droit règle la luminosité)
-- Réglage : brightness_swipe (activé par défaut).

local Device = require("device")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local T = require("core.i18n").T

local Brightness = {}

local EDGE = 0.15         -- largeur de la zone « bord » (part de la largeur de l'écran)
local SENSITIVITY = 1.5   -- un glissement sur toute la hauteur couvre 1,5 × la plage du réglage

local function enabled()
    local ok, S = pcall(require, "sefirah_settings")
    if not ok or type(S) ~= "table" then return true end
    local ok2, v = pcall(S.get, S, "brightness_swipe")
    return not (ok2 and v == false)
end

local function toast(text)
    local Notification = require("ui/widget/notification")
    UIManager:show(Notification:new{ text = text, timeout = 1 })
end

-- Applique un glissement de `dist` pixels (haut = +, bas = −) au réglage de l'éclairage.
local function adjust_brightness(powerd, up, dist, sh)
    local fl_min, fl_max = tonumber(powerd.fl_min) or 0, tonumber(powerd.fl_max) or 24
    local levels = math.max(1, fl_max - fl_min)
    local delta = math.max(1, math.floor(dist / sh * levels * SENSITIVITY + 0.5))
    local cur = tonumber(powerd:frontlightIntensity()) or fl_min
    local new = math.max(fl_min, math.min(fl_max, cur + (up and delta or -delta)))
    if new > fl_min and powerd.isFrontlightOn and not powerd:isFrontlightOn() and powerd.turnOnFrontlight then
        powerd:turnOnFrontlight()
    end
    powerd:setIntensity(new)
    pcall(function()
        UIManager:broadcastEvent(require("ui/event"):new("FrontlightStateChanged"))
    end)
    toast(string.format(T("Luminosité : %d %%"), math.floor((new - fl_min) * 100 / levels + 0.5)))
end

-- Chaleur : l'API PUBLIQUE de KOReader (powerd:setWarmth / :frontlightWarmth) parle toujours en 0..100,
-- quelle que soit l'échelle native de la liseuse (0..10 sur beaucoup de Kobo, 0..24 sur Kindle…).
-- powerd.fl_warmth_min/max sont, eux, dans l'échelle NATIVE : les mélanger avec l'API publique bloquait
-- la chaleur à 10 ou 24 (donc plus froide), alors que la bulle affichait 100 %. On reste donc en 0..100.
local WARMTH_MIN, WARMTH_MAX = 0, 100

local function adjust_warmth(powerd, up, dist, sh)
    local levels = WARMTH_MAX - WARMTH_MIN
    local delta = math.max(1, math.floor(dist / sh * levels * SENSITIVITY + 0.5))
    local cur = tonumber(powerd.frontlightWarmth and powerd:frontlightWarmth() or powerd.fl_warmth) or WARMTH_MIN
    local new = math.max(WARMTH_MIN, math.min(WARMTH_MAX, cur + (up and delta or -delta)))
    -- Liseuse sans mélangeur (anciens Kobo à lumière naturelle) : la chaleur ne s'applique que si l'éclairage
    -- est allumé. On l'allume, comme pour la luminosité.
    if powerd.isFrontlightOn and not powerd:isFrontlightOn() and powerd.turnOnFrontlight then
        powerd:turnOnFrontlight()
    end
    powerd:setWarmth(new)
    pcall(function()
        UIManager:broadcastEvent(require("ui/event"):new("FrontlightStateChanged"))
    end)
    -- On affiche la valeur réellement appliquée (relue sur l'appareil quand c'est possible).
    local shown = tonumber(powerd.frontlightWarmth and powerd:frontlightWarmth()) or new
    toast(string.format(T("Chaleur : %d %%"), math.floor((shown - WARMTH_MIN) * 100 / levels + 0.5)))
end

-- Renvoie true si le geste a été utilisé (l'appelant ne fait alors rien d'autre).
function Brightness.handleSwipe(ges)
    if not enabled() then return false end
    if not ges or not ges.pos then return false end
    local has_fl = false
    pcall(function() has_fl = Device:hasFrontlight() and true or false end)
    if not has_fl then return false end

    local Screen = Device.screen
    local sw, sh = Screen:getWidth(), Screen:getHeight()
    local x = ges.pos.x
    local left, right = x <= sw * EDGE, x >= sw * (1 - EDGE)
    if not (left or right) then return false end   -- pas sur un bord

    -- Glissement (à peu près) vertical ? Les diagonales comptent : un doigt qui longe le bord
    -- dévie souvent un peu. « east » / « west » purs = tourne-page, on n'y touche pas.
    local dir = ges.direction or ""
    local up, vertical, dist
    if ges.end_pos then
        local dx, dy = ges.end_pos.x - ges.pos.x, ges.end_pos.y - ges.pos.y
        vertical = math.abs(dy) > math.abs(dx)
        up = dy < 0
        dist = math.abs(dy)
    else
        up = dir:find("north") ~= nil
        vertical = up or dir:find("south") ~= nil
        dist = tonumber(ges.distance) or 0
    end
    if not vertical then return false end

    local ok, err = pcall(function()
        local powerd = Device:getPowerDevice()
        local natural = false
        pcall(function() natural = Device:hasNaturalLight() and true or false end)
        if right and natural and powerd.setWarmth then
            adjust_warmth(powerd, up, dist, sh)
        else
            adjust_brightness(powerd, up, dist, sh)
        end
    end)
    if not ok then logger.warn("Sefirah/Brightness :", tostring(err)) end
    return ok and true or false
end

return Brightness
