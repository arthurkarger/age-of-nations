local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local D = {}

function D.site(sim, n, kind, x, z, rot)
    local err = R.fit(n, kind, x, z, rot, n.buildings, sim.map.nodes)
    if err then
        return err
    end
    local w, d = R.dimension(kind, rot)
    -- A captured outpost can overlap its former owner's territory. The
    -- strongest local claim wins, with no building on a disputed footprint.
    for _, p in sim.players do
        if p == n then
            continue
        end
        for _, b in p.buildings do
            local a, c = R.dimension(b.kind, b.rot)
            local gap = if kind == "road" or b.kind == "road" then 0 else 8
            if math.abs(x - b.x) < (w + a) / 2 + gap and math.abs(z - b.z) < (d + c) / 2 + gap then
                return "Outra construção ocupa a área."
            end
        end
        for _, dx in { -w / 2, 0, w / 2 } do
            for _, dz in { -d / 2, 0, d / 2 } do
                local theirs = R.depth(p, x + dx, z + dz)
                if theirs >= 0 and theirs >= R.depth(n, x + dx, z + dz) then
                    return "Território de outra nação."
                end
            end
        end
    end
    local level = R.foundation(sim.map.sectors, x, z, w, d)
    if not level then
        return "Escolha um terreno seco e plano."
    end
    if kind == "post" then
        -- Reserve unused starting areas too, so late joiners always have a capital.
        for seat, pos in sim.map.seats do
            if seat ~= n.seat and R.dist(x, z, pos[1], pos[2]) < (R.radius + R.outpostRadius) ^ 2 then
                return "Região reservada. Escolha outra direção."
            end
        end
        for _, other in sim.players do
            if other ~= n then
                for _, b in other.buildings do
                    if b.kind == "post" and R.dist(x, z, b.x, b.z) < (2 * R.outpostRadius) ^ 2 then
                        return "Já existe uma reivindicação nesta região."
                    end
                end
            end
        end
    end
    return nil, level
end

function D.complete(sim, n, b)
    if b.kind == "post" then
        table.insert(
            n.posts,
            { id = b.id, x = b.x, z = b.z, radius = if b.province then R.radius else R.outpostRadius }
        )
        sim.boundaries += 1
    elseif b.kind == "home" then
        n.cap = math.min(n.cap + 5, R.maxPopulation)
    elseif b.kind == "road" then
        local w, d = R.dimension(b.kind, b.rot)
        local indexed = {}
        for x = b.x - w / 2, b.x + w / 2 - 1, 4 do
            for z = b.z - d / 2, b.z + d / 2 - 1, 4 do
                local index = R.cell(x, z)
                if indexed[index] then
                    continue
                end
                indexed[index] = true
                sim.roads[index] = sim.roads[index] or {}
                table.insert(sim.roads[index], b)
            end
        end
    end
end

function D.roadBonus(sim, x, z)
    local candidates = sim.roads[R.cell(x, z)]
    if not candidates then
        return 1
    end
    for _, b in candidates do
        local w, d = R.dimension(b.kind, b.rot)
        if math.abs(x - b.x) <= w / 2 and math.abs(z - b.z) <= d / 2 then
            return 1.4
        end
    end
    return 1
end
function D.remove(sim, n)
    for index, segments in sim.roads do
        for j = #segments, 1, -1 do
            if segments[j].owner == n.id then
                table.remove(segments, j)
            end
        end
        if #segments == 0 then
            sim.roads[index] = nil
        end
    end
    sim.boundaries += 1
end
local bonuses = { farm = "mill", tree = "sawmill", rock = "mine" }
function D.harvest(n, node)
    local multiplier = R.taxRates[n.rate].yield
    for _, b in n.buildings do
        if b.progress == 1 and b.kind == bonuses[node.kind] and R.dist(b.x, b.z, node.x, node.z) <= 80 ^ 2 then
            multiplier *= 1.5
            break
        end
    end
    if n.food == 0 then
        multiplier *= 0.65
    end
    return math.round((if node.kind == "farm" then 16 else 20) * multiplier)
end
function D.budget(n)
    local upkeep = 0
    for _, b in n.buildings do
        if b.progress == 1 then
            upkeep += R.houses[b.kind].upkeep or 1
        end
    end
    local income = #n.units * R.taxRates[n.rate].coins
    local food = math.ceil(#n.units / 3)
    return {
        rate = n.rate,
        income = income * 6,
        expense = upkeep * 6,
        net = (income - upkeep) * 6,
        food = food * 6,
    }
end
function D.tick(n, dt)
    -- Accrue revenue continuously so a last-second tax change only applies
    -- to that fraction of the period. Keep fractional coins for the next payout.
    n.accrued += #n.units * R.taxRates[n.rate].coins * dt / 10
    n.tax += dt
    if n.tax >= 10 - 1e-7 then
        n.tax -= 10
        local budget = D.budget(n)
        local payment = math.floor(n.accrued + 1e-7)
        n.accrued -= payment
        n.cash = math.max(0, n.cash + payment - budget.expense / 6)
        n.food = math.max(0, n.food - budget.food / 6)
    end
end
function D.sell(n, id)
    for _, b in n.buildings do
        if b.id == id and b.kind == "market" and b.progress == 1 then
            if n.stock < R.sale.stock then
                return "Saldo insuficiente para vender."
            end
            n.stock -= R.sale.stock
            n.cash += R.sale.cash
            return nil
        end
    end
    return "Selecione um mercado concluído da sua nação."
end
return D
