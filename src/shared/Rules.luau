-- Grid geometry and costs shared by the authoritative simulation and the placement preview.
local cfg = require(if script then script.Parent:WaitForChild("Config") else "./Config")
local R = {
    half = cfg.MapSize / 2,
    side = cfg.MapSize / 8,
    tiles = cfg.MapSize / 32,
    radius = 128,
    dragThreshold = 10,
    year = 1800,
    yearSeconds = 90,
    maxPopulation = 45,
    houses = {
        hall = { label = "Centro da cidade", w = 32, d = 24 },
        home = { label = "Casa", w = 16, d = 16, cash = 60, stock = 70, seconds = 10 },
        farm = { label = "Fazenda", w = 32, d = 24, cash = 80, stock = 110, seconds = 14 },
        depot = { label = "Centro de coleta", w = 24, d = 16, cash = 75, stock = 90, seconds = 12 },
    },
    jobs = {
        worker = { label = "Trabalhador", cash = 40, food = 45, seconds = 8, speed = 15, sight = 67 },
        scout = { label = "Explorador", cash = 60, food = 65, seconds = 12, speed = 25, sight = 119 },
    },
    colors = { "3C79BD", "C14B3D", "44805B", "9764B2", "D49330", "208E99", "A04F70", "404B63" },
    trims = { "F8E5B9", "F8F5E8", "E9B759", "202E44" },
    cultures = { "Russa", "Europeia ocidental" },
    patterns = { "Faixa", "Tricolor", "Cruz", "Bicolor" },
    symbols = { "Estrela", "Sol", "Torre", "Losango" },
    starts = {
        "Al",
        "Bel",
        "Cor",
        "Dor",
        "El",
        "Fal",
        "Gal",
        "Hal",
        "Iver",
        "Lor",
        "Nor",
        "Ost",
        "Rav",
        "Sol",
        "Val",
        "Zar",
    },
    endings = {
        "véria",
        "dória",
        "mar",
        "lândia",
        "ânia",
        "vênia",
        "ária",
        "mont",
        "ésia",
        "éria",
        "ônia",
        "via",
    },
}
function R.name(a, b)
    return R.starts[a] .. R.endings[b]
end
function R.dist(x, z, a, b)
    return (x - a) ^ 2 + (z - b) ^ 2
end
function R.cell(x, z)
    return math.floor((x + R.half) / 8) + math.floor((z + R.half) / 8) * R.side + 1
end
function R.coords(i)
    return ((i - 1) % R.side) * 8 + 4 - R.half, math.floor((i - 1) / R.side) * 8 + 4 - R.half
end
function R.tile(x, z)
    return math.floor((x + R.half) / 32) + math.floor((z + R.half) / 32) * R.tiles + 1
end
function R.origin(i)
    return (i - 1) % R.tiles * 32 - R.half, math.floor((i - 1) / R.tiles) * 32 - R.half
end
function R.snap(v)
    return math.round(v / 8) * 8
end
function R.dimension(kind, rot)
    local b = R.houses[kind]
    if rot % 2 == 1 then
        return b.d, b.w
    end
    return b.w, b.d
end
function R.fit(n, kind, x, z, rot, buildings, nodes)
    local w, d = R.dimension(kind, rot)
    if (math.abs(x - n.x) + w / 2) ^ 2 + (math.abs(z - n.z) + d / 2) ^ 2 > R.radius ^ 2 then
        return "Construa dentro da fronteira."
    end
    for _, b in buildings do
        local a, c = R.dimension(b.kind, b.rot)
        if math.abs(b.x - x) < (w + a) / 2 + 8 and math.abs(b.z - z) < (d + c) / 2 + 8 then
            return "Deixe uma passagem entre edifícios."
        end
    end
    for _, p in nodes do
        if math.abs(p.x - x) < w / 2 + 4 and math.abs(p.z - z) < d / 2 + 4 then
            return "Há recursos no terreno."
        end
    end
    return nil
end
return table.freeze(R)
