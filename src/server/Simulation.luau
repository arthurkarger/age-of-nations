local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local Atlas = require(if script then script.Parent.Atlas else "./Atlas")
local Routes = require(if script then script.Parent.Routes else "./Routes")
local Vision = require(if script then script.Parent.Vision else "./Vision")
local D = require(if script then script.Parent.Development else "./Development")
local Combat = require(if script then script.Parent.Combat else "./Combat")
local C = require(if script then script.Parent.Conquest else "./Conquest")
local AI = require(if script then script.Parent.Strategist else "./Strategist")
local Sim = {}
Sim.populate = AI.populate
Sim.__index = Sim
Sim.snapshot = Vision.snapshot

function Sim.new(random, seed)
    return setmetatable({
        map = Atlas.new(seed or (random and random:NextInteger(1, 10000000))),
        random = random,
        players = {},
        results = {},
        time = 0,
        serial = 0,
        shots = {},
        shotId = 0,
        revisions = {},
        reserved = {},
        roads = {},
        boundaries = 0,
    }, Sim)
end
local function key(sim)
    sim.serial += 1
    return sim.serial
end
local function unit(sim, n, kind, x, z)
    local u = {
        id = key(sim),
        x = x,
        z = z,
        kind = kind,
        action = "idle",
        owner = n.id,
        hp = R.jobs[kind].hp,
        load = 0,
        orders = {},
        yaw = math.pi,
        clock = 0,
    }
    table.insert(n.units, u)
    return u
end
local function structure(sim, n, kind, x, z, rot, progress, level)
    local b = {
        id = key(sim),
        kind = kind,
        x = x,
        z = z,
        rot = rot,
        progress = progress,
        hp = R.houses[kind].hp,
        queue = if kind == "barracks" then {} else nil,
        owner = n.id,
        y = level or 0,
    }
    Routes.reserve(sim.map.blocked, b, true)
    table.insert(n.buildings, b)
    return b
end
function Sim:found(id, leader, name, flag, culture)
    if self.players[id] then
        return nil, "Você já tem uma nação."
    end
    for _, p in self.players do
        if p.name:lower() == name:lower() then
            return nil, "Esse nome já está em uso."
        end
    end
    local available = {}
    for i = 1, #self.map.seats do
        if not self.reserved[i] then
            table.insert(available, i)
        end
    end
    -- Keep human seats available as friends arrive, even after AI creation.
    if #available == 0 and self.campaign and not self.spawningBot then
        local candidate
        for _, p in self.players do
            if p.bot and (not candidate or (candidate.ally and not p.ally)) then
                candidate = p
            end
        end
        if candidate then
            local seat = candidate.seat
            self:remove(candidate.id)
            table.insert(available, seat)
        end
    end
    local index = if self.random and #available > 1 then self.random:NextInteger(1, #available) else 1
    local seat = available[index]
    local at = seat and self.map.seats[seat]
    if not at then
        return nil, "Os seis territórios deste servidor estão ocupados."
    end
    local x, z = at[1], at[2]
    self.reserved[seat] = true
    local n = {
        id = id,
        name = name,
        leader = leader,
        flag = flag,
        culture = culture,
        seat = seat,
        founded = self.time,
        wars = {},
        x = x,
        z = z,
        cash = 1000,
        stock = 500,
        food = 300,
        cap = 15,
        units = {},
        buildings = {},
        queue = {},
        view = {},
        explored = {},
        contacts = {},
        revisions = {},
        tax = 0,
        rate = 2,
        posts = {},
        accrued = 0,
    }
    self.players[id] = n
    self.boundaries += 1
    structure(self, n, "hall", x, z, 0, 1)
    for j = -2, 2 do
        unit(self, n, "worker", x + j * 8 + 4, z + 20)
    end
    unit(self, n, "scout", x + 36, z + 12)
    if not self.spawningBot then
        for _, p in self.players do
            if not p.bot and p.ally then
                C.declare(self, p, n)
            end
        end
    end
    return n
end
function Sim:remove(id)
    local p = self.players[id]
    if not p then
        return
    end
    self.reserved[p.seat] = false
    -- Invalidate references in other players' queued orders even on a fast rejoin.
    for _, u in p.units do
        if u.hp then
            u.hp = 0
        end
    end
    for _, b in p.buildings do
        if b.province then
            self.reserved[b.province] = false
        end
        if b.hp then
            b.hp = 0
        end
        Routes.reserve(self.map.blocked, b, nil)
    end
    D.remove(self, p)
    self.players[id] = nil
    self.serial += 1
    for _, n in self.players do
        n.contacts[id] = nil
        n.wars[id] = nil
        if n.bot then
            n.bot.memory[id] = nil
            if n.bot.target == id then
                n.bot.target = nil
                table.clear(n.bot.squad)
                n.bot.nextWave = self.time + 38
            end
        end
        if n.ally == id then
            n.ally = nil
            C.notify(n, "A nação aliada deixou a partida.")
        end
    end
end

local function stop(u)
    u.action, u.clock = "idle", 0
    u.auto, u.attackTime, u.repath = nil, nil, nil
    u.path, u.goal, u.job, u.target, u.resume = nil, nil, nil, nil, nil
end
local function walk(sim, u, job, x, z, target)
    local occupied
    if target then
        occupied = {}
        for _, p in sim.players do
            for _, other in p.units do
                if other ~= u and other.target == target then
                    local cell = other.path and other.path[1] or R.cell(other.x, other.z)
                    occupied[cell] = true
                end
            end
        end
    end
    local path = Routes.find(sim.map.blocked, u, x, z, target, occupied)
    if not path then
        stop(u)
        return false
    end
    u.path, u.job, u.target, u.goal = path, job, target, { x, z }
    u.action, u.clock = "walk", 0
    return true
end
local function go(sim, u, job, o)
    return walk(sim, u, job, o.x, o.z, o)
end
local function deliver(sim, n, u)
    local best, distance = nil, math.huge
    for _, b in n.buildings do
        if b.progress == 1 and (b.kind == "hall" or b.kind == "depot" or b.kind == "post") then
            local d = R.dist(u.x, u.z, b.x, b.z)
            if d < distance then
                best, distance = b, d
            end
        end
    end
    return go(sim, u, "drop", best)
end
local function work(sim, n, u, node)
    if node.kind == "farm" and (node.hp <= 0 or node.owner ~= n.id) then
        stop(u)
        return false
    end
    if u.load > 0 then
        u.resume = node
        return deliver(sim, n, u)
    end
    if node.kind == "farm" then
        return go(sim, u, "farm", node)
    end
    if node.left <= 0 then
        -- Closed forest interiors may have no free working cell. Avoid stalling
        -- the group if the nearest remaining trunk cannot be approached.
        local candidates = {}
        for t in n.view do
            for _, other in sim.map.groups[t] do
                if other.kind ~= node.kind or other.left <= 0 then
                    continue
                end
                local d = R.dist(node.x, node.z, other.x, other.z)
                if d > 72 ^ 2 then
                    continue
                end
                for _, offset in { -1, 1, -R.side, R.side, -R.side - 1, -R.side + 1, R.side - 1, R.side + 1 } do
                    if not sim.map.blocked[other.id + offset] then
                        table.insert(candidates, { node = other, distance = d })
                        break
                    end
                end
            end
        end
        table.sort(candidates, function(a, b)
            return a.distance < b.distance or (a.distance == b.distance and a.node.id < b.node.id)
        end)
        for j = 1, math.min(3, #candidates) do
            local nextNode = candidates[j].node
            if go(sim, u, nextNode.kind, nextNode) then
                return true
            end
        end
        stop(u)
        return false
    end
    return go(sim, u, node.kind, node)
end
local function number(x)
    return type(x) == "number" and x == x and math.abs(x) < R.half
end
local function building(n, id)
    for _, b in n.buildings do
        if b.id == id then
            return b
        end
    end
    return nil
end
local function selected(n, ids, workerOnly)
    local list, desired = {}, {}
    if type(ids) == "table" then
        for j = 1, math.min(#ids, R.maxPopulation) do
            if type(ids[j]) == "number" and ids[j] > 0 then
                desired[ids[j]] = true
            end
        end
    end
    for _, u in n.units do
        if desired[u.id] and (not workerOnly or u.kind == "worker") then
            table.insert(list, u)
        end
    end
    return list
end
local function validKind(k, types)
    return type(k) == "string" and types[k]
end
local function occupied(sim, x, z, kind, rot)
    local w, d = R.dimension(kind, rot)
    for _, p in sim.players do
        for _, u in p.units do
            if math.abs(u.x - x) < w / 2 + 1 and math.abs(u.z - z) < d / 2 + 1 then
                return true
            end
        end
    end
    return false
end
-- Queue only validated destinations or server-owned targets, never the remote packet.
local function submit(sim, n, u, job, append, fromQueue)
    if append and not fromQueue and (u.job or #u.orders > 0) then
        table.insert(u.orders, job)
        return true
    end
    if not append then
        table.clear(u.orders)
    end
    stop(u)
    local b = job.object
    if job.op == "assist" and (b.owner ~= n.id or b.hp == 0) then
        return false
    end
    if job.op == "attack" then
        u.job, u.target = "attack", b
        return true
    elseif job.op == "move" then
        return walk(sim, u, "move", job.x, job.z)
    elseif job.op == "gather" then
        return work(sim, n, u, b)
    elseif b.progress < 1 then
        return go(sim, u, "build", b)
    elseif b.kind == "farm" then
        return work(sim, n, u, b)
    elseif u.load > 0 and (b.kind == "depot" or b.kind == "post" or b.kind == "hall") then
        return go(sim, u, "drop", b)
    end
    return false
end
function Sim:order(n, o)
    if self.finished or self.players[n.id] ~= n then
        return "Partida encerrada."
    end
    if o.op == "surrender" then
        if o.confirm ~= true then
            return "Confirme a rendição."
        end
        C.surrender(self, n)
        C.check(self)
        return nil
    elseif o.op == "ally" or o.op == "war" then
        if type(o.id) ~= "number" then
            return "Escolha uma nação."
        end
        return C.relate(self, n, o.op, o.id)
    end
    local k = o.kind
    if o.op == "tax" then
        if type(k) ~= "number" or k % 1 ~= 0 or not R.taxRates[k] then
            return "Imposto inválido."
        end
        n.rate = k
        return nil
    elseif o.op == "sell" then
        return D.sell(n, o.id)
    elseif o.op == "train" then
        local cost = validKind(k, R.jobs)
        if not cost then
            return "Unidade inválida."
        end
        local queue = n.queue
        if cost.hp then
            local b = building(n, o.id)
            if not b or b.kind ~= "barracks" or b.progress ~= 1 then
                return "Selecione um quartel concluído da sua nação."
            end
            queue = b.queue
        end
        if #n.units + Combat.reserved(n) >= n.cap then
            return "Sem vagas. Construa uma casa."
        end
        if #queue >= 5 then
            return "Fila de recrutamento cheia."
        end
        if n.cash < cost.cash or n.food < cost.food then
            return "Faltam moedas ou alimentos."
        end
        n.cash -= cost.cash
        n.food -= cost.food
        table.insert(queue, { kind = k, time = cost.seconds })
        return nil
    end
    local combatOrder = o.op == "attack" or o.op == "drill" or o.op == "capture"
    local list = selected(n, o.ids, not combatOrder and o.op ~= "move" and o.op ~= "stop")
    if combatOrder then
        for j = #list, 1, -1 do
            if not list[j].hp then
                table.remove(list, j)
            end
        end
    end
    if #list == 0 then
        return "Selecione uma unidade adequada."
    end
    local append = o.append == true and o.op ~= "stop"
    if append then
        for _, u in list do
            if #u.orders >= R.orderLimit then
                return "Fila cheia. Limite de 8 ordens por unidade."
            end
        end
    end
    if o.op == "capture" then
        for _, p in self.players do
            if not C.hostile(n, p) then
                continue
            end
            for _, b in p.buildings do
                if b.id == o.id and b.progress == 1 and R.capture[b.kind] and n.view[R.tile(b.x, b.z)] then
                    local army = {}
                    for _, u in list do
                        table.insert(army, u.id)
                    end
                    return self:order(n, { op = "move", ids = army, x = b.x, z = b.z, append = append })
                end
            end
        end
        return "Escolha um posto ou uma capital inimiga à vista."
    elseif combatOrder then
        local target
        if
            o.op == "drill"
            and number(o.x)
            and number(o.z)
            and n.view[R.tile(o.x, o.z)]
            and not self.map.blocked[R.cell(o.x, o.z)]
        then
            target = { kind = "drill", x = o.x, z = o.z }
        elseif o.op == "attack" then
            target = Combat.target(self, n, o.id)
        end
        if not target then
            return if o.op == "drill"
                then "Escolha um chão livre e visível."
                else "Escolha uma tropa ou uma construção inimiga à vista."
        end
        for _, u in list do
            submit(self, n, u, { op = "attack", object = target }, append)
        end
    elseif o.op == "stop" then
        for _, u in list do
            table.clear(u.orders)
            stop(u)
        end
    elseif o.op == "move" and number(o.x) and number(o.z) then
        if #list == 1 then
            submit(self, n, list[1], { op = "move", x = o.x, z = o.z }, append)
        else
            local formation
            if type(o.formation) == "number" and R.formations[o.formation] then
                for _, u in list do
                    if u.hp then
                        formation = o.formation
                        break
                    end
                end
            end
            local paths = Routes.group(self.map.blocked, list, o.x, o.z, formation)
            for _, u in list do
                local path = paths[u.id]
                local x, z = path.x or o.x, path.z or o.z
                if append and (u.job or #u.orders > 0) then
                    table.insert(u.orders, { op = "move", x = x, z = z })
                else
                    table.clear(u.orders)
                    stop(u)
                    u.path, u.goal, u.job, u.action = path, { x, z }, "move", "walk"
                end
            end
        end
    elseif o.op == "gather" and type(o.id) == "number" then
        local node = self.map.nodes[o.id]
        if not node or not n.view[R.tile(node.x, node.z)] then
            return "Recurso fora da visão."
        end
        for _, u in list do
            submit(self, n, u, { op = "gather", object = node }, append)
        end
    elseif o.op == "assist" then
        local b = building(n, o.id)
        if not b then
            return "Escolha uma construção sua."
        end
        for _, u in list do
            submit(self, n, u, { op = "assist", object = b }, append)
        end
    elseif o.op == "build" and validKind(k, R.houses) and k ~= "hall" then
        if not number(o.x) or not number(o.z) or not number(o.rot) or o.rot % 1 ~= 0 or o.rot < 0 or o.rot > 3 then
            return "Posição inválida."
        end
        local x, z = R.snap(o.x), R.snap(o.z)
        local err, level = D.site(self, n, k, x, z, o.rot)
        if err then
            return err
        end
        if k ~= "road" and occupied(self, x, z, k, o.rot) then
            return "Afaste as unidades da obra."
        end
        local cost = R.houses[k]
        if n.cash < cost.cash or n.stock < cost.stock then
            return "Faltam moedas ou recursos."
        end
        local b = structure(self, n, k, x, z, o.rot, 0, level)
        local assigned = false
        for _, u in list do
            if append and (u.job or #u.orders > 0) and not Routes.find(self.map.blocked, u, x, z, b) then
                continue
            end
            if submit(self, n, u, { op = "assist", object = b }, append) then
                assigned = true
            end
        end
        if not assigned then
            Routes.reserve(self.map.blocked, b, nil)
            table.remove(n.buildings)
            return "Não há acesso a essa obra."
        end
        n.cash -= cost.cash
        n.stock -= cost.stock
    else
        return "Ordem inválida."
    end
    return nil
end
local function recruit(sim, n, base, queue, dt)
    local q = queue[1]
    if not q then
        return
    end
    q.time = math.max(0, q.time - dt)
    if q.time > 1e-6 then
        return
    end
    local used = {}
    for _, p in sim.players do
        for _, u in p.units do
            used[R.cell(u.x, u.z)] = true
        end
    end
    local w, d = R.dimension(base.kind or "hall", base.rot or 0)
    for ring = 1, 12 do
        for col = -ring, ring - 1 do
            for _, pair in { { col, ring }, { col, -ring - 1 }, { ring, col }, { -ring - 1, col } } do
                local x, z = base.x + pair[1] * 8 + 4, base.z + pair[2] * 8 + 4
                local i = R.cell(x, z)
                if math.abs(x - base.x) <= w * 0.5 and math.abs(z - base.z) <= d * 0.5 then
                    continue
                end
                if math.abs(x) < R.half and math.abs(z) < R.half and not sim.map.blocked[i] and not used[i] then
                    unit(sim, n, table.remove(queue, 1).kind, x, z)
                    return
                end
            end
        end
    end
end
local function advance(sim, u, dt)
    local travel = R.jobs[u.kind].speed * dt * D.roadBonus(sim, u.x, u.z)
    while #u.path > 0 do
        local path = u.path
        local i, x, z = path.waypoint, path.wx, path.wz
        -- Commit to each straight segment until arrival. New construction
        -- invalidates it immediately, while ordinary ticks reuse it.
        if not i or path.revision ~= sim.serial then
            i = nil
            for j = math.max(1, #path - 9), #path do
                local px, pz = R.coords(path[j])
                if j == 1 and path.x then
                    px, pz = path.x, path.z
                end
                if Routes.clear(sim.map.blocked, u.x, u.z, px, pz) then
                    i, x, z = j, px, pz
                    path.waypoint, path.wx, path.wz, path.revision = i, x, z, sim.serial
                    break
                end
            end
        end
        if not i then
            if u.job == "attack" then
                u.path = nil
            else
                walk(sim, u, u.job, u.goal[1], u.goal[2], u.target)
            end
            return
        end
        local dx, dz = x - u.x, z - u.z
        local d = math.sqrt(dx * dx + dz * dz)
        if d > 1e-6 then
            u.yaw = math.atan2(-dx, -dz)
        end
        if d > travel then
            u.x += travel * dx / d
            u.z += travel * dz / d
            return
        end
        u.x, u.z = x, z
        travel -= d
        path.waypoint = nil
        for _ = #path, i, -1 do
            table.remove(path)
        end
    end
    u.path = nil
    if u.job == "attack" then
        u.action = "idle"
        return
    end
    if u.job == "move" then
        stop(u)
        return
    end
    u.action = u.job
    u.yaw = math.atan2(u.x - u.target.x, u.z - u.target.z)
end
local function update(sim, n, u, dt)
    if u.hp and (u.job == "attack" or (not u.job and #u.orders == 0)) then
        Combat.update(sim, n, u, stop, advance, dt)
        return
    end
    if u.target and u.target.progress and (u.target.owner ~= n.id or u.target.hp == 0) then
        stop(u)
        if u.load > 0 then
            deliver(sim, n, u)
        end
        return
    end
    if u.path then
        advance(sim, u, dt)
        return
    end
    if not u.job then
        return
    end
    local t = u.target
    u.clock += dt
    if u.job == "build" then
        if t.progress < 1 then
            t.progress = math.min(1, t.progress + dt / R.houses[t.kind].seconds)
            if t.progress == 1 then
                D.complete(sim, n, t)
            end
        end
        if t.progress >= 1 then
            stop(u)
            if t.kind == "farm" and #u.orders == 0 then
                work(sim, n, u, t)
            end
        end
    elseif u.job == "drop" then
        n[u.cargo] += u.load
        u.load, u.carry = 0, nil
        local resume = u.resume
        stop(u)
        if resume and #u.orders == 0 then
            work(sim, n, u, resume)
        end
    elseif u.clock >= 2.6 then
        local farming = u.job == "farm"
        if not farming and t.left <= 0 then
            if #u.orders > 0 then
                stop(u)
            else
                work(sim, n, u, t)
            end
            return
        end
        local amount = D.harvest(n, t)
        u.load = if farming then amount else math.min(amount, t.left)
        u.carry = t.kind
        u.cargo = if farming then "food" else "stock"
        if not farming then
            t.left -= u.load
            if t.left == 0 then
                sim.map.nodes[t.id], sim.map.blocked[t.id] = nil, nil
                local tile = R.tile(t.x, t.z)
                sim.revisions[tile] = (sim.revisions[tile] or 0) + 1
            end
        end
        work(sim, n, u, t)
    end
end
function Sim:step(dt)
    if self.finished or not next(self.players) then
        return
    end
    self.time += dt
    Combat.begin(self)
    if self.campaign then
        AI.step(self)
    end
    for _, n in self.players do
        D.tick(n, dt)
        recruit(self, n, n, n.queue, dt)
        for _, b in n.buildings do
            if b.queue and b.progress == 1 then
                recruit(self, n, b, b.queue, dt)
            end
        end
        for _, u in n.units do
            update(self, n, u, dt)
            if not u.job and #u.orders > 0 then
                submit(self, n, u, table.remove(u.orders, 1), true, true)
            end
        end
    end
    Combat.finish(self)
    C.step(self, dt)
end
return Sim
