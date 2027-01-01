-- Sizes are measured in screen pixels after Roblox accounts for its icons and device cutouts.
-- The two strips can independently move to the upper edge of the normal safe area.
local function fit(width, height, freeWidth, freeHeight)
    local portrait = height > width
    local scale = if portrait
        then math.min(width / 450, height / 686, 1)
        else math.min(width / 694, height / 345, 0.98)
    local room = math.max(0, freeWidth - 8)
    local cap = math.min(0.93, (freeHeight - 3) / 40)
    local pair = math.min(cap, (room - 8) / 588)
    local bar, rail
    if pair >= 0.79 then
        bar =
            { top = true, x = math.max(4, math.min((freeWidth - 376 * pair) / 2, freeWidth - 12 - 588 * pair)), y = 1, k = pair }
        rail = { top = true, x = freeWidth - 4 - 212 * pair, y = 1, k = pair }
    elseif math.min(cap, room / 376) >= 0.76 then
        local k = math.min(cap, room / 376)
        bar = { top = true, x = (freeWidth - 376 * k) / 2, y = 1, k = k }
        rail = { top = false, x = width - 4 - 212 * scale, y = 1, k = scale }
    else
        local r = math.min(cap, room / 212)
        local both = r < 0.72 and width >= 485
        local k = if both then math.min((width - 16) / 588, 0.93) else math.min((width - 8) / 376, 0.93)
        bar = { top = false, x = if both then 4 else (width - 376 * k) / 2, y = 1, k = k }
        if r >= 0.72 then
            rail = { top = true, x = freeWidth - 4 - 212 * r, y = 1, k = r }
        else
            rail = { top = false, x = width - 4 - 212 * k, y = if both then 1 else 4 + 36 * k, k = k }
        end
    end
    return scale, bar, rail
end
return fit
