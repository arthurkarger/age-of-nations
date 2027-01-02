-- Cache the public shape of each claim once per change of ownership. A
-- recipient gets only the segments and minimap tints within their own sight.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local Borders = {}

local function add(pieces, x, z, angle, color)
    if math.abs(x) < R.half and math.abs(z) < R.half then
        table.insert(pieces, { x, z, angle, color })
    end
end

local function rebuild(sim)
    local claims = {}
    for _, n in sim.players do
        local function register(p, radius)
            table.insert(claims, { x = p.x, z = p.z, r = radius, n = n, color = n.flag[1] })
        end
        register(n, R.radius)
        for _, p in n.posts do
            register(p, p.radius)
        end
    end
    local pieces = {}
    local function exposed(x, z, depth)
        for _, c in claims do
            if c.r > depth and R.dist(x, z, c.x, c.z) < (c.r - depth - 0.01) ^ 2 then
                return false
            end
        end
        return true
    end
    for i, a in claims do
        local steps = if a.r == R.radius then 80 else 60
        for k = 1, steps do
            local angle = k * 2 * math.pi / steps
            local x, z = a.x + a.r * math.cos(angle), a.z + a.r * math.sin(angle)
            if exposed(x, z, 0) then
                add(pieces, x, z, angle, a.color)
            end
        end
        -- Where two countries overlap, trace the points of equal claim
        -- depth using the distances to both centres. Draw one stripe per side.
        for j = 1, i - 1 do
            local b = claims[j]
            if a.n == b.n then
                continue
            end
            local d = math.sqrt(R.dist(a.x, a.z, b.x, b.z))
            local k = a.r - b.r
            if d >= a.r + b.r or d <= math.abs(k) then
                continue
            end
            local ux, uz = (b.x - a.x) / d, (b.z - a.z) / d
            local reach = math.sqrt(math.max(0, a.r ^ 2 - ((a.r ^ 2 - b.r ^ 2 + d ^ 2) / (2 * d)) ^ 2))
            local count = math.ceil(2 * reach / 10)
            for m = 1, count do
                local v = (m - (count + 1) / 2) * 2 * reach / count
                local u = (d + k * math.sqrt(1 + 4 * v ^ 2 / (d ^ 2 - k ^ 2))) / 2
                local x, z = a.x + u * ux - v * uz, a.z + u * uz + v * ux
                local da, db = math.sqrt(u ^ 2 + v ^ 2), math.sqrt((u - d) ^ 2 + v ^ 2)
                if exposed(x, z, a.r - da) then
                    local theta = math.atan2((z - a.z) / da - (z - b.z) / db, (x - a.x) / da - (x - b.x) / db)
                    local dx, dz = 0.65 * math.cos(theta), 0.65 * math.sin(theta)
                    add(pieces, x - dx, z - dz, theta, a.color)
                    add(pieces, x + dx, z + dz, theta, b.color)
                end
            end
        end
    end
    sim.lines = pieces
    sim.lineRevision = sim.boundaries
end

function Borders.fill(sim, packet, view)
    if sim.lineRevision ~= sim.boundaries then
        rebuild(sim)
    end
    for _, v in sim.lines do
        if view[R.tile(v[1], v[2])] then
            table.insert(packet.borders, v)
        end
    end
    local tint = {}
    for t in view do
        local x, z = R.origin(t)
        local best, color = 0, nil
        for _, p in sim.players do
            local value = R.depth(p, x + 16, z + 16)
            if value > best then
                best, color = value, p.flag[1]
            end
        end
        if color then
            table.insert(tint, { t, color })
        end
    end
    packet.claims = tint
end
return Borders
