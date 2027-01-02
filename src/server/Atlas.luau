-- Vale dos Três Vaus. No spawn locations, terrain or resource instances replicate at startup.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local A = {}
local anchors = { { -688, -624 }, { 680, 624 }, { -672, 624 }, { 696, -632 }, { -480, 0 }, { 488, 8 } }
local ridges = {
    { -310, -820, 210, 170, 39 },
    { -465, -920, 183, 159, 31 },
    { 310, -400, 140, 210, 31 },
    { 412, -513, 161, 145, 35 },
    { -346, 335, 190, 178, 39 },
    { -504, 395, 164, 112, 24 },
    { 330, 848, 202, 158, 42 },
    { 768, 301, 172, 138, 33 },
    { -930, -203, 202, 180, 36 },
    { 876, -121, 158, 188, 37 },
    { -73, 564, 110, 111, 26 },
}
-- Keep the seed private. A common set of ford locations lets both sides
-- validate bridge placement without sending the river or starting positions.
local function layout(seed)
    local state = seed
    local function draw(a, b)
        state = state * 48271 % 2147483647
        return a + math.floor(state / 2147483647 * (b - a + 1))
    end
    local world =
        { seats = {}, peaks = {}, lakes = {}, phase = draw(1, 4000) / 100, bend = draw(-98, 98), width = draw(27, 38) }
    for _, p in anchors do
        table.insert(world.seats, { p[1] + 8 * draw(-9, 9), p[2] + 8 * draw(-9, 9) })
    end
    for _, p in ridges do
        local cx, cz = p[1] + draw(-125, 125), p[2] + draw(-120, 120)
        local angle = draw(1, 628) / 100
        for j = -1, 1 do
            table.insert(
                world.peaks,
                {
                    cx + math.cos(angle) * j * 78,
                    cz + math.sin(angle) * j * 78,
                    p[3] * draw(64, 105) / 100,
                    p[4] * draw(66, 106) / 100,
                    p[5] + draw(-6, 10) - math.abs(j) * 6,
                }
            )
        end
    end
    for _, sign in { -1, 1 } do
        table.insert(world.lakes, { sign * draw(518, 838), -sign * draw(230, 380), draw(78, 135), draw(79, 126) })
        table.insert(world.lakes, { sign * draw(354, 722), sign * draw(787, 915), draw(62, 101), draw(52, 88) })
    end
    return world
end
local function ground(world, x, z)
    local nearest = math.huge
    for _, p in world.seats do
        nearest = math.min(nearest, R.dist(x, z, p[1], p[2]))
    end
    if nearest < 134 ^ 2 then
        return 0
    end
    local k = math.clamp((math.sqrt(nearest) - 134) / 57, 0, 1)
    local noise = math.noise(x / 80, z / 80, world.phase)
    local pass = math.min(math.abs(z - 8), math.abs(z + 536), math.abs(z - 536))
    local twist = math.clamp((pass - 24) / 145, 0, 1)
    local channel = 96 * math.sin(z / 202)
        + 46 * math.sin(z / 94)
        + twist * (world.bend * math.sin(z / 162 + world.phase) + 33 * math.sin(z / 76 + world.phase))
    local bank = math.abs(x - channel) - world.width + noise * 14
    for _, lake in world.lakes do
        local dx, dz = (x - lake[1]) / lake[3], (z - lake[2]) / lake[4]
        bank = math.min(bank, (math.sqrt(dx * dx + dz * dz) - 1) * 92 + noise * 25)
    end
    local y = math.min(0, (bank - 14) * 0.39)
    if bank > 19 then
        local rise = 0
        for _, p in world.peaks do
            if math.abs(x - p[1]) > p[3] or math.abs(z - p[2]) > p[4] then
                continue
            end
            local a, b = (x - p[1]) / p[3], (z - p[2]) / p[4]
            rise = math.max(rise, (1 - math.sqrt(a * a + b * b)) * p[5])
        end
        y = (rise * (1 + noise * 0.44) + math.noise(x / 117, z / 117, world.phase + 13) * 5 + math.abs(noise) * 5)
            * math.min(1, (bank - 19) / 28)
    end
    -- Broad valleys meet every bridge. A winding north/south trail on
    -- each bank stays free even when a ridge crosses a pass.
    local trail = math.abs(math.abs(x) - 338 - 22 * math.sin(z / 98 + world.phase))
    if bank > 14 then
        y = math.min(y, 4 + math.max(0, math.min(trail, pass) - 24) * 0.57)
    end
    for _, b in R.bridges do
        local edge = math.max(math.abs(z - b.z) - 8, math.abs(x - b.x) - 64, 0)
        if edge < 20 then
            local deck = math.clamp((math.abs(x - b.x) - 38) / 18, 0, 1)
            y = y * (edge / 20) + (1 - edge / 20) * math.min(0, y) * (1 - deck)
        end
    end
    return math.clamp(math.round(y * k), -13, 46)
end
-- One character per 4-stud voxel column, cached and sent once per discovery.
local function sector(world, index)
    local x, z = R.origin(index)
    local data = {}
    for j = 2, 30, 4 do
        for i = 2, 30, 4 do
            table.insert(data, string.char(64 + ground(world, x + i, z + j)))
        end
    end
    return table.concat(data)
end

local function generate(seed)
    local world = layout(seed)
    local map = { seats = world.seats, biomes = {}, sectors = {}, blocked = {}, nodes = {}, groups = {} }
    for t = 1, R.tiles ^ 2 do
        map.sectors[t] = sector(world, t)
        local x, z = R.origin(t)
        local climate = math.noise((x + 16) / 407, (z + 16) / 407, world.phase + 33) - z / 2900
        map.biomes[t] = if climate > 0.21 then "taiga" elseif climate < -0.2 then "steppe" else "prairie"
        map.groups[t] = {}
    end
    local function resource(i, kind)
        if map.blocked[i] then
            return
        end
        local x, z = R.coords(i)
        local n = { id = i, x = x, z = z, kind = kind, left = if kind == "tree" then 140 else 230 }
        map.nodes[i] = n
        map.blocked[i] = true
        table.insert(map.groups[R.tile(x, z)], n)
    end
    for i = 1, R.side ^ 2 do
        local x, z = R.coords(i)
        local data = map.sectors[R.tile(x, z)]
        local a = math.floor(x % 32 / 8) * 2 + math.floor(z % 32 / 8) * 16 + 1
        local low, high = 100, -100
        for _, v in { a, a + 1, a + 8, a + 9 } do
            local h = data:byte(v) - 64
            low, high = math.min(low, h), math.max(high, h)
        end
        if (low <= -4 or high > 12) and not R.onBridge(x, z) then
            map.blocked[i] = true
        end
    end
    -- Equal access to wood and stone at all six starts. Leave two open axes.
    for _, s in world.seats do
        for _, o in
            {
                { -44, -20 },
                { -52, -28 },
                { -60, -20 },
                { -52, -12 },
                { -36, -36 },
                { -44, -52 },
                { -68, -44 },
                { -36, -20 },
                { -44, -36 },
                { -52, -44 },
                { -60, -36 },
                { -60, -28 },
                { -76, -52 },
                { -84, -44 },
                { -84, -60 },
                { -92, -68 },
                { 36, -84 },
                { 44, -76 },
                { 52, -84 },
                { 60, -76 },
                { 68, -92 },
                { 44, -92 },
                { 84, 12 },
                { 92, 20 },
                { 84, 28 },
                { 100, 28 },
                { 100, 36 },
                { 108, 12 },
                { -92, 28 },
                { -100, 36 },
                { -92, 52 },
                { -100, 52 },
                { -108, 44 },
                { 28, 60 },
                { 44, 44 },
                { 52, 68 },
                { 60, 52 },
                { 68, 60 },
                { 76, 76 },
                { 36, 52 },
                { 44, 60 },
                { 52, 52 },
                { 60, 68 },
                { -76, 68 },
                { -84, 76 },
                { -76, 84 },
                { 52, -28, "rock" },
                { 60, -36, "rock" },
                { 68, -28, "rock" },
                { -52, 44, "rock" },
            }
        do
            resource(R.cell(s[1] + o[1], s[2] + o[2]), o[3] or "tree")
        end
    end
    local scatter = seed
    for i = 1, R.side ^ 2 do
        local x, z = R.coords(i)
        local near = false
        for _, p in world.seats do
            if R.dist(x, z, p[1], p[2]) < 151 ^ 2 then
                near = true
                break
            end
        end
        scatter = scatter * 48271 % 2147483647
        local chance = scatter / 2147483647
        if
            not near
            and not map.blocked[i]
            and math.abs(z - 8) > 23
            and math.abs(math.abs(z) - 536) > 23
            and math.abs(math.abs(x) - 338 - 22 * math.sin(z / 98 + world.phase)) > 19
        then
            local biome = map.biomes[R.tile(x, z)]
            local line = if biome == "taiga" then 0.075 elseif biome == "steppe" then 0.30 else 0.155
            local forest = math.noise(x / 118, z / 118, world.phase) + 0.36 * math.noise(
                x / 48,
                z / 48,
                world.phase + 7
            )
            local density = math.clamp(0.28 + (forest - line) * 1.6, 0.28, 0.78)
            if (forest > line and chance < density) or chance < 0.014 then
                resource(i, "tree")
            elseif chance > 0.987 then
                resource(i, "rock")
            end
        end
    end
    return map
end
-- Verify connectivity after resources have become obstacles. Do not rely
-- on the noise parameters alone to guarantee a route between all six starts.
local function connected(map)
    local first = map.seats[1]
    local start = R.cell(first[1], first[2] + 20)
    local seen, open = { [start] = true }, { start }
    local remaining = {}
    for _, p in map.seats do
        remaining[R.cell(p[1], p[2] + 20)] = true
    end
    local head = 1
    while head <= #open do
        local i = open[head]
        head += 1
        remaining[i] = nil
        if not next(remaining) then
            return true
        end
        for _, j in { i - 1, i + 1, i - R.side, i + R.side } do
            if
                j > 0
                and j <= R.side ^ 2
                and not seen[j]
                and not map.blocked[j]
                and math.abs((i - 1) % R.side - (j - 1) % R.side) <= 1
            then
                seen[j] = true
                table.insert(open, j)
            end
        end
    end
    return false
end
function A.new(seed)
    seed = seed or 173
    for _ = 1, 3 do
        local map = generate(seed)
        if connected(map) then
            return map
        end
        seed = seed * 16807 % 2147483647
    end
    return generate(173)
end
return A
