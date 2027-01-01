-- Interpolate in simulation time. A small queue absorbs uneven packet arrival.
-- Never predict past an authoritative endpoint or through an obstacle.
local Motion = {}
function Motion.new(at, x, y, z, yaw, action)
    return { cursor = at - 0.03, samples = { { at, x, y, z, yaw, action } }, yaw = yaw }
end
function Motion.push(track, at, x, y, z, yaw, action)
    local samples = track.samples
    if samples[#samples][1] >= at then
        return
    end
    table.insert(samples, { at, x, y, z, yaw, action })
    track.cursor = math.max(track.cursor, at - 0.32)
    while #samples > 6 do
        table.remove(samples, 1)
    end
end
function Motion.step(track, dt)
    local samples = track.samples
    local newest = samples[#samples][1]
    local rate = 1 + math.clamp((newest - track.cursor - 0.18) * 0.55, -0.06, 0.14)
    track.cursor = math.min(newest, track.cursor + dt * rate)
    while #samples > 1 and track.cursor >= samples[2][1] do
        table.remove(samples, 1)
    end
    local a, b = samples[1], samples[2] or samples[1]
    local fraction = if a == b then 1 else math.clamp((track.cursor - a[1]) / (b[1] - a[1]), 0, 1)
    local delta = b[5] - track.yaw
    track.yaw += math.atan2(math.sin(delta), math.cos(delta)) * (1 - math.exp(-17 * dt))
    local action = if a[2] ~= b[2] or a[4] ~= b[4] then "walk" else b[6]
    return a[2] + (b[2] - a[2]) * fraction,
        a[3] + (b[3] - a[3]) * fraction,
        a[4] + (b[4] - a[4]) * fraction,
        track.yaw,
        action
end
return Motion
