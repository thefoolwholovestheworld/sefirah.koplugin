-- core/statusbar.lua — heure et batterie regroupées dans le coin haut droit,
-- dessinées par-dessus les écrans plein écran de Sefirah. Mises à jour à chaque
-- rafraîchissement de l'écran (pas de minuterie, pour économiser la batterie).
local Blitbuffer = require("ffi/blitbuffer")
local Device     = require("device")
local Font       = require("ui/font")
local TextWidget = require("ui/widget/textwidget")
local Screen     = Device.screen

local StatusBar = {}

-- Marge à droite : laisse la place à la roue des paramètres / au bouton ≡.
local RIGHT_GAP = Screen:scaleBySize(56)

local function battery_text()
    local power = Device:getPowerDevice()
    local text = tostring(power:getCapacity()) .. "%"
    if power.isCharging and power:isCharging() then text = "+" .. text end
    return text
end

local function draw(bb, right, y, text)
    local w = TextWidget:new{ text = text, face = Font:getFace("cfont", 15), bold = true, fgcolor = Blitbuffer.COLOR_BLACK }
    local size, pad = w:getSize(), Screen:scaleBySize(4)
    local left = right - size.w - 2 * pad
    bb:paintRect(left, y, size.w + 2 * pad, size.h, Blitbuffer.COLOR_WHITE)
    w:paintTo(bb, left + pad, y)
    w:free()
end

function StatusBar.paint(bb, x, y, width)
    local text = os.date("%H:%M")
    -- pcall : un appareil sans batterie ne doit jamais faire planter l'affichage.
    local ok, battery = pcall(battery_text)
    if ok then text = text .. "    " .. battery end
    pcall(draw, bb, x + width - RIGHT_GAP, y, text)
end

return StatusBar
