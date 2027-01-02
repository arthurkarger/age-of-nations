local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local D = require(if script then script.Parent.Development else "./Development")
local Combat = require(if script then script.Parent.Combat else "./Combat")
local C = require(if script then script.Parent.Conquest else "./Conquest")
local Borders = require(if script then script.Parent.Borders else "./Borders")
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
local function near(sim, n, p)
    for _, u in n.units do
        local depth = R.depth(p, u.x, u.z)
        if depth >= 0 then
            local strongest = true
            for _, other in sim.players do
                if other ~= p and R.depth(other, u.x, u.z) > depth then
                    strongest = false
                    break
                end
            end
            if strongest then
                return true
            end
        end
    end
    return false
end
local function profile(p)
    return { id = p.id, name = p.name, leader = p.leader, flag = p.flag, culture = p.culture, ai = p.bot ~= nil }
end
-- Per-recipient snapshots. Never expose other players' capital coordinates, orders,
-- balances or resource quantities. A reliable event carries terrain deltas in order.
function V.sight(n)
    local seen = {}
    reveal(seen, n.x, n.z, R.radius + 27)
    for _, p in n.posts do
        reveal(seen, p.x, p.z, p.radius + 27)
    end
    for _, u in n.units do
        reveal(seen, u.x, u.z, R.jobs[u.kind].sight)
    end
    return seen
end
function V.discover(sim, n)
    for id, p in sim.players do
        if n ~= p and not n.contacts[id] and near(sim, n, p) then
            n.contacts[id] = profile(p)
        end
    end
end
function V.snapshot(sim, n)
    local seen, terrain, lit, dim = V.sight(n), {}, {}, {}
    V.discover(sim, n)
    local nodes = {}
    for t in seen do
        if not n.view[t] then
            table.insert(lit, t)
        end
        if not n.explored[t] then
            n.explored[t] = true
            table.insert(terrain, { t, sim.map.sectors[t], sim.map.biomes[t] })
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
        time = sim.time,
        notice = n.notice,
        noticeId = n.noticeId,
        ally = n.ally,
        rivals = 0,
        bots = 0,
        terrain = terrain,
        lit = lit,
        dim = dim,
        nodes = nodes,
        nation = profile(n),
        x = n.x,
        z = n.z,
        year = R.year + math.floor(sim.time / R.yearSeconds),
        cash = n.cash,
        posts = n.posts,
        budget = D.budget(n),
        stock = n.stock,
        food = n.food,
        cap = n.cap,
        population = #n.units,
        reserved = Combat.reserved(n),
        shots = {},
        units = {},
        buildings = {},
        borders = {},
        contacts = {},
        queue = #n.queue,
        training = n.queue[1] and math.ceil(n.queue[1].time) or 0,
    }
    for _, e in sim.shots do
        if e.id > (n.lastShot or 0) and seen[R.tile(e.x, e.z)] and seen[R.tile(e.tx, e.tz)] then
            table.insert(packet.shots, e)
        end
    end
    n.lastShot = sim.shotId
    local borderChanged = not n.bordersReady or #lit > 0 or #dim > 0 or n.members ~= sim.boundaries
    n.bordersReady = true
    n.members = sim.boundaries
    if not borderChanged then
        packet.borders = nil
    end
    for id, p in sim.players do
        local own = n == p
        if not own and id ~= n.ally then
            packet.rivals += 1
        end
        if p.bot then
            packet.bots += 1
        end
        local relation = if own then "own" else C.relation(n, p)
        local publicOwner = if own or n.contacts[id] then id else 0
        for _, u in p.units do
            if own or seen[R.tile(u.x, u.z)] then
                table.insert(packet.units, {
                    id = u.id,
                    owner = publicOwner,
                    relation = relation,
                    kind = u.kind,
                    x = u.x,
                    z = u.z,
                    color = p.flag[1],
                    culture = p.culture,
                    action = u.action,
                    yaw = u.yaw,
                    hp = u.hp,
                    focus = if own and u.job == "attack" then u.target.id else nil,
                    queued = if own then #u.orders else nil,
                    carry = u.carry,
                    load = if own then u.load else nil,
                })
            end
        end
        for _, b in p.buildings do
            if own or seen[R.tile(b.x, b.z)] then
                table.insert(packet.buildings, {
                    id = b.id,
                    owner = publicOwner,
                    relation = relation,
                    kind = b.kind,
                    x = b.x,
                    z = b.z,
                    rot = b.rot,
                    hp = b.hp,
                    province = b.province ~= nil,
                    siege = if b.siege
                        then {
                            percent = math.floor(100 * b.siege.elapsed / R.capture[b.kind].seconds),
                            blocked = b.siege.blocked,
                            ours = b.siege.side == n.id,
                        }
                        else nil,
                    queue = if own and b.queue then #b.queue else nil,
                    training = if own and b.queue and b.queue[1] then math.ceil(b.queue[1].time) else nil,
                    y = b.y,
                    progress = math.floor(100 * b.progress),
                    flag = p.flag,
                    culture = p.culture,
                })
            end
        end
    end
    if borderChanged then
        Borders.fill(sim, packet, seen)
    end
    for _, contact in n.contacts do
        local copy = table.clone(contact)
        local p = sim.players[contact.id]
        copy.relation = C.relation(n, p)
        copy.canAlly = p.bot ~= nil and not p.ally and not n.ally and packet.rivals > 1
        table.insert(packet.contacts, copy)
    end
    table.sort(packet.contacts, function(a, b)
        return a.id < b.id
    end)
    return packet
end
return V
