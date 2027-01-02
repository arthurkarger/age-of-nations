-- Grid geometry and costs shared by the authoritative simulation and the placement preview.
local cfg = require(if script then script.Parent:WaitForChild("Config") else "./Config")
local R = {
    half = cfg.MapSize / 2,
    side = cfg.MapSize / 8,
    tiles = cfg.MapSize / 32,
    radius = 128,
    dragThreshold = 10,
    outpostRadius = 96,
    maxPosts = 8,
    capture = {
        hall = { radius = 40, minimum = 3, seconds = 30 },
        post = { radius = 28, minimum = 1, seconds = 12 },
    },
    orderLimit = 8,
    taxRates = {
        { name = "Baixos", coins = 2, yield = 1.2 },
        { name = "Médios", coins = 3, yield = 1 },
        { name = "Altos", coins = 5, yield = 0.8 },
    },
    sale = { stock = 50, cash = 75 },
    catalog = {
        { "home", "farm", "depot" },
        { "sawmill", "mine", "mill" },
        { "post", "market", "road" },
        { "barracks" },
    },
    formations = { "Linha", "Coluna", "Dispersa" },
    explanation = {
        barracks = "Recruta mosqueteiros, cavalaria e canhões.",
        home = "Acomoda mais 5 habitantes.",
        farm = "Envie trabalhadores para cultivar alimentos.",
        depot = "Recebe madeira, pedra e alimentos.",
        post = "Expande a fronteira em 96 studs e recebe cargas.",
        sawmill = "Mais 50% de madeira num raio de 80 studs.",
        mine = "Mais 50% de pedra num raio de 80 studs.",
        mill = "Mais 50% de alimentos num raio de 80 studs.",
        market = "Troque 50 recursos por 75 moedas.",
        road = "Movimento 40% mais rápido sobre a estrada.",
    },
    year = 1800,
    yearSeconds = 90,
    maxPopulation = 45,
    houses = {
        barracks = { label = "Quartel", w = 24, d = 16, cash = 150, stock = 135, seconds = 16, upkeep = 4, hp = 540 },
        post = { label = "Posto avançado", w = 16, d = 16, cash = 180, stock = 150, seconds = 20, upkeep = 4 },
        sawmill = { hp = 330, label = "Serraria", w = 24, d = 16, cash = 100, stock = 90, seconds = 13, upkeep = 2 },
        mine = { hp = 350, label = "Mina", w = 24, d = 16, cash = 100, stock = 90, seconds = 13, upkeep = 2 },
        mill = { hp = 280, label = "Moinho", w = 16, d = 16, cash = 120, stock = 100, seconds = 14, upkeep = 2 },
        market = { hp = 380, label = "Mercado", w = 24, d = 16, cash = 125, stock = 105, seconds = 16, upkeep = 3 },
        road = { label = "Estrada", w = 32, d = 8, cash = 10, stock = 12, seconds = 3, upkeep = 0 },
        hall = { label = "Centro da cidade", w = 32, d = 24 },
        home = { hp = 240, label = "Casa", w = 16, d = 16, cash = 60, stock = 70, seconds = 10 },
        farm = { hp = 180, label = "Fazenda", w = 32, d = 24, cash = 80, stock = 110, seconds = 14 },
        depot = { hp = 300, label = "Centro de coleta", w = 24, d = 16, cash = 75, stock = 90, seconds = 12 },
    },
    jobs = {
        musketeer = {
            label = "Mosqueteiro",
            cash = 55,
            food = 40,
            seconds = 8,
            speed = 15,
            sight = 81,
            hp = 90,
            range = 52,
            damage = 18,
            cycle = 2.0,
        },
        cavalry = {
            label = "Cavalaria",
            cash = 90,
            food = 65,
            seconds = 12,
            speed = 24,
            sight = 96,
            hp = 145,
            range = 8,
            damage = 22,
            cycle = 1.3,
        },
        cannon = {
            label = "Canhão",
            cash = 140,
            food = 55,
            seconds = 17,
            speed = 10,
            sight = 104,
            hp = 115,
            range = 85,
            damage = 48,
            cycle = 4.3,
        },
        worker = { label = "Trabalhador", cash = 40, food = 45, seconds = 8, speed = 15, sight = 67 },
        scout = { label = "Explorador", cash = 60, food = 65, seconds = 12, speed = 25, sight = 119 },
    },
    colors = { "3C79BD", "C14B3D", "44805B", "9764B2", "D49330", "208E99", "A04F70", "404B63" },
    trims = { "F8E5B9", "F8F5E8", "E9B759", "202E44" },
    cultures = { "Russa", "Europeia ocidental", "Egípcia", "Sul-americana" },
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
R.bridges = {}
for _, z in { -536, 8, 536 } do
    table.insert(
        R.bridges,
        { x = math.round((96 * math.sin(z / 202) + 46 * math.sin(z / 94)) / 8) * 8, z = z, width = 128, depth = 16 }
    )
end
function R.onBridge(x, z)
    for _, b in R.bridges do
        if math.abs(x - b.x) <= b.width / 2 and math.abs(z - b.z) <= b.depth / 2 then
            return true
        end
    end
    return false
end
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
-- Positive depth means the point belongs to at least one completed claim.
function R.depth(n, x, z)
    local best = R.radius - math.sqrt(R.dist(n.x, n.z, x, z))
    for _, center in n.posts or {} do
        best = math.max(best, (center.radius or R.outpostRadius) - math.sqrt(R.dist(center.x, center.z, x, z)))
    end
    return best
end
function R.contains(n, x, z)
    return R.depth(n, x, z) >= 0
end
function R.elevation(data, x, z): number?
    if math.abs(x) >= R.half or math.abs(z) >= R.half then
        return nil
    end
    local tile = data[R.tile(x, z)]
    if not tile then
        return nil
    end
    local index = math.floor(x % 32 / 4) + 8 * math.floor(z % 32 / 4) + 1
    return tile:byte(index) - 64
end
-- Preview and server read the same 4-stud terrain samples.
function R.foundation(data, x, z, w, d)
    local low, high = math.huge, -math.huge
    for px = x - w / 2 + 2, x + w / 2 - 2, 4 do
        for pz = z - d / 2 + 2, z + d / 2 - 2, 4 do
            local h = R.elevation(data, px, pz)
            if not h or h <= -3 or h > 11 then
                return nil
            end
            low, high = math.min(low, h), math.max(high, h)
        end
    end
    if high - low > 3 then
        return nil
    end
    return (high + low) * 0.5
end
function R.fit(n, kind, x, z, rot, buildings, nodes)
    local w, d = R.dimension(kind, rot)
    if math.abs(x) + w / 2 >= R.half or math.abs(z) + d / 2 >= R.half then
        return "Fora do mapa."
    end
    if kind == "post" then
        local depth = R.depth(n, x, z)
        if depth < 0 or depth > 40 then
            return "Coloque o posto no lado interno da fronteira, até 40 studs dela."
        end
    else
        for _, a in { -1, 1 } do
            for _, c in { -1, 1 } do
                if not R.contains(n, x + a * w / 2, z + c * d / 2) then
                    return "Construa dentro da fronteira."
                end
            end
        end
    end
    for _, bridge in R.bridges do
        if math.abs(bridge.x - x) < (bridge.width + w) / 2 and math.abs(bridge.z - z) < (bridge.depth + d) / 2 then
            return "Mantenha livre a passagem da ponte."
        end
    end
    local posts = 0
    for _, b in buildings do
        local a, c = R.dimension(b.kind, b.rot)
        local gap = if kind == "road" or b.kind == "road" then 0 else 8
        if math.abs(b.x - x) < (w + a) / 2 + gap and math.abs(b.z - z) < (d + c) / 2 + gap then
            return if gap == 0 then "Já existe uma obra aí." else "Deixe uma passagem entre edifícios."
        end
        if b.kind == "post" and (not b.owner or b.owner == n.id or (n.nation and b.owner == n.nation.id)) then
            posts += 1
            if kind == "post" and R.dist(x, z, b.x, b.z) < 56 ^ 2 then
                return "Afaste o posto do anterior."
            end
        end
    end
    if kind == "post" and posts >= R.maxPosts then
        return "Limite de postos atingido."
    end
    for _, p in nodes do
        if math.abs(p.x - x) < w / 2 + 4 and math.abs(p.z - z) < d / 2 + 4 then
            return "Há recursos no terreno."
        end
    end
    return nil
end
return table.freeze(R)
