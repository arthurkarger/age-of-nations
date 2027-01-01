-- A second press must be on the same unit. Selection is private to the local player.
local Selection = {}
function Selection.tap(selected, units, owner, id, additive, now, previous)
    local u = units[id] and units[id].u
    if not u or u.owner ~= owner then
        return nil
    end
    if not additive and previous and previous.id == id and now - previous.at <= 0.36 then
        table.clear(selected)
        for key, entry in units do
            if entry.u.owner == owner and entry.u.kind == u.kind then
                selected[key] = true
            end
        end
        return nil
    end
    if not additive then
        table.clear(selected)
    end
    if additive and selected[id] then
        selected[id] = nil
    else
        selected[id] = true
    end
    if not additive then
        return { id = id, at = now }
    end
    return nil
end
return Selection
