local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local V = {}
local function reveal(view, x, z, r)
    for b = math.max(0, math.floor((z - r + R.half) / 32)), math.min(R.tiles - 1, math.floor((z + r + R.half) / 32)) do
        for a = math.max(0, math.floor((x - r + R.half) / 32)), math.min(R.tiles - 1, math.floor((x + r + R.half) / 32)) do
            if R.dist(x, z, a * 32 + 16 - R.half, b * 32 + 16 - R.half) <= r * r then
                view[a + b * R.tiles + 1] = true
            end
        end
    end
end
local function near(n, p)
    for _, u in n.units do
        if R.dist(u.x, u.z, p.x, p.z) <= R.radius ^ 2 then
            return true
        end
    end
    return false
end
local function profile(p)
    return { id = p.id, name = p.name, leader = p.leader, flag = p.flag, culture = p.culture }
end
-- Per-recipient snapshots. Never expose other players' capital coordinates, orders,
-- balances or resource quantities. A reliable event carries terrain deltas in order.
function V.snapshot(sim, n)
    local seen, terrain, lit, dim = {}, {}, {}, {}
    reveal(seen, n.x, n.z, R.radius + 27)
    for _, u in n.units do
        reveal(seen, u.x, u.z, R.jobs[u.kind].sight)
    end
    local nodes = {}
    for t in seen do
        if not n.view[t] then
            table.insert(lit, t)
        end
        if not n.explored[t] then
            n.explored[t] = true
            table.insert(terrain, { t, sim.map.sectors[t] })
        end
        if not n.view[t] or n.revisions[t] ~= sim.revisions[t] then
            local changes = {}
            for _, node in sim.map.groups[t] do
                if node.left > 0 then
                    table.insert(changes, { id = node.id, x = node.x, z = node.z, kind = node.kind })
                end
            end
            table.insert(nodes, { t, changes })
            n.revisions[t] = sim.revisions[t]
        end
    end
    for t in n.view do
        if not seen[t] then
            table.insert(dim, t)
        end
    end
    n.view = seen
    local packet = {
        terrain = terrain,
        lit = lit,
        dim = dim,
        nodes = nodes,
        nation = profile(n),
        x = n.x,
        z = n.z,
        year = R.year + math.floor(sim.time / R.yearSeconds),
        cash = n.cash,
        stock = n.stock,
        food = n.food,
        cap = n.cap,
        population = #n.units,
        units = {},
        buildings = {},
        borders = {},
        contacts = {},
        queue = #n.queue,
        training = n.queue[1] and math.ceil(n.queue[1].time) or 0,
    }
    local borderChanged = not n.bordersReady or #lit > 0 or #dim > 0 or n.members ~= sim.serial
    n.bordersReady = true
    n.members = sim.serial
    if not borderChanged then
        packet.borders = nil
    end
    for id, p in sim.players do
        local own = n == p
        if not own and not n.contacts[id] and near(n, p) then
            n.contacts[id] = profile(p)
        end
        local publicOwner = if own or n.contacts[id] then id else 0
        for _, u in p.units do
            if own or seen[R.tile(u.x, u.z)] then
                table.insert(
                    packet.units,
                    {
                        id = u.id,
                        owner = publicOwner,
                        kind = u.kind,
                        x = u.x,
                        z = u.z,
                        color = p.flag[1],
                        culture = p.culture,
                        action = u.action,
                        yaw = u.yaw,
                        load = if own then u.load else nil,
                    }
                )
            end
        end
        for _, b in p.buildings do
            if own or seen[R.tile(b.x, b.z)] then
                table.insert(
                    packet.buildings,
                    {
                        id = b.id,
                        owner = publicOwner,
                        kind = b.kind,
                        x = b.x,
                        z = b.z,
                        rot = b.rot,
                        progress = math.floor(100 * b.progress),
                        flag = p.flag,
                        culture = p.culture,
                    }
                )
            end
        end
        if not borderChanged then
            continue
        end
        for i = 1, 64 do
            local angle = i * math.pi / 32
            local x, z = p.x + R.radius * math.cos(angle), p.z + R.radius * math.sin(angle)
            if own or seen[R.tile(x, z)] then
                table.insert(packet.borders, { x, z, angle, p.flag[1] })
            end
        end
    end
    for _, contact in n.contacts do
        table.insert(packet.contacts, contact)
    end
    table.sort(packet.contacts, function(a, b)
        return a.id < b.id
    end)
    return packet
end
return V
