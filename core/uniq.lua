-- Sefirah est un FORK de Mythos (https://github.com/unitreign/Mythos)
-- par unitreign, sous licence GPL-3.0. Modifié par thefoolwholovestheworld.
-- Sefirah is a FORK of Mythos by unitreign (GPL-3.0), modified by thefoolwholovestheworld.

-- core/uniq.lua — anti-doublons des listes de Parcourir (valable pour TOUTES les extensions).
-- Pourquoi : Parcourir enchaîne des pages de la source jusqu'à remplir l'écran. Quand un site renvoie la
-- même page au-delà de la dernière (ou répète un titre), le même roman s'affichait plusieurs fois.
local Uniq = {}

-- Clé d'un élément de liste : source (sites mixtes) + chemin, sans « / » final ni ancre.
function Uniq.key(nv)
    if type(nv) ~= "table" then return tostring(nv) end
    local id = tostring(nv.path or nv.sourceUrl or nv.url or nv.name or nv.title or "")
    id = id:gsub("#.*$", ""):gsub("/+$", "")
    return tostring(nv.source_id or "") .. "|" .. id
end

-- Marque comme déjà vus tous les éléments de `list`.
function Uniq.mark(seen, list)
    for _, nv in ipairs(list or {}) do seen[Uniq.key(nv)] = true end
    return seen
end

-- Ne garde que les éléments pas encore vus (et les marque) : les doublons, y compris au sein
-- de la même liste, disparaissent. Garde l'ordre d'origine.
function Uniq.fresh(novels, seen)
    local out = {}
    for _, nv in ipairs(novels or {}) do
        local k = Uniq.key(nv)
        if not seen[k] then seen[k] = true; out[#out + 1] = nv end
    end
    return out
end

return Uniq
