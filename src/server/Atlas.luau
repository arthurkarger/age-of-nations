-- Vale dos Três Vaus. No spawn locations, terrain or resource instances replicate at startup.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local A = {}
A.seats = { { -688, -624 }, { 680, 624 }, { -672, 624 }, { 696, -632 }, { -480, 0 }, { 488, 8 } }
local peaks = {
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
local function ground(x, z)
    local nearest = math.huge
    for _, p in A.seats do
        nearest = math.min(nearest, R.dist(x, z, p[1], p[2]))
    end
    if nearest < 134 ^ 2 then
        return 0
    end
    local k = math.clamp((math.sqrt(nearest) - 134) / 57, 0, 1)
    local noise = math.noise(x / 80, z / 80, 0.31)
    local bank = math.abs(x - 96 * math.sin(z / 202) - 46 * math.sin(z / 94)) - 34 + noise * 13
    bank = math.min(
        bank,
        math.sqrt(R.dist(x, z, -693, 307)) - 102 + noise * 18,
        math.sqrt(R.dist(x, z, 662, -302)) - 110 + noise * 19
    )
    local y = math.min(0, (bank - 14) * 0.39)
    if bank > 19 then
        local rise = 0
        for _, p in peaks do
            local a, b = (x - p[1]) / p[3], (z - p[2]) / p[4]
            rise = math.max(rise, (1 - math.sqrt(a * a + b * b)) * p[5])
        end
        y = (rise * (1 + noise * 0.44) + math.noise(x / 117, z / 117, 1.7) * 7 + math.abs(noise) * 5)
            * math.min(1, (bank - 19) / 28)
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
local function sector(index)
    local x, z = R.origin(index)
    local data = {}
    for j = 2, 30, 4 do
        for i = 2, 30, 4 do
            table.insert(data, string.char(64 + ground(x + i, z + j)))
        end
    end
    return table.concat(data)
end

function A.new()
    local map = { sectors = {}, blocked = {}, nodes = {}, groups = {} }
    for t = 1, R.tiles ^ 2 do
        map.sectors[t] = sector(t)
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
    for _, s in A.seats do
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
    local seed = 173
    for i = 1, R.side ^ 2 do
        local x, z = R.coords(i)
        local near = false
        for _, p in A.seats do
            if R.dist(x, z, p[1], p[2]) < 151 ^ 2 then
                near = true
                break
            end
        end
        seed = seed * 48271 % 2147483647
        local chance = seed / 2147483647
        if not near and not map.blocked[i] and math.abs(z) > 25 and math.abs(math.abs(z) - 540) > 19 then
            local forest = math.noise(x / 116, z / 116, 0.67) + math.noise(x / 55, z / 55, 3) * 0.24
            if (forest > 0.16 and chance < 0.48) or chance < 0.013 then
                resource(i, "tree")
            elseif chance > 0.987 then
                resource(i, "rock")
            end
        end
    end
    return map
end
return A
