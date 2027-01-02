-- Damage is committed after everyone acts. No client supplies damage, owner,
-- cooldown, hit point or sight information.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local Routes = require(if script then script.Parent.Routes else "./Routes")
local C = require(if script then script.Parent.Conquest else "./Conquest")
local Battle = {}

function Battle.reserved(n)
    local total = #n.queue
    for _, b in n.buildings do
        if b.queue then
            total += #b.queue
        end
    end
    return total
end

local function visible(sim, n, t)
    if not n.view[R.tile(t.x, t.z)] then
        return false
    end
    if t.kind == "drill" then
        return true
    end
    return C.hostile(n, sim.players[t.owner]) and t.hp and t.hp > 0 and (not t.progress or t.progress == 1)
end

function Battle.target(sim, n, id)
    for _, p in sim.players do
        if n ~= p then
            for _, list in { p.units, p.buildings } do
                for _, v in list do
                    if v.id == id and visible(sim, n, v) then
                        return v
                    end
                end
            end
        end
    end
end

function Battle.begin(sim)
    sim.damage = {}
    sim.pathsLeft = 10
    while sim.shots[1] and sim.shots[1].at < sim.time - 0.65 do
        table.remove(sim.shots, 1)
    end
end

-- A guard fires at hostile troops, never at a building without a direct order.
local function acquire(sim, n, u)
    if sim.time < (u.scan or 0) then
        return
    end
    u.scan = sim.time + 0.4 + u.id % 3 * 0.07
    local candidate
    local best = math.max(26, R.jobs[u.kind].range) ^ 2
    for _, p in sim.players do
        if p ~= n then
            for _, v in p.units do
                if not v.hp then
                    continue
                end
                local d = R.dist(u.x, u.z, v.x, v.z)
                if
                    d <= best
                    and visible(sim, n, v)
                    and (u.kind ~= "musketeer" or Routes.clear(sim.map.blocked, u.x, u.z, v.x, v.z))
                then
                    candidate, best = v, d
                end
            end
        end
    end
    if candidate then
        u.job, u.target, u.auto = "attack", candidate, { x = u.x, z = u.z }
    end
end

local function strike(sim, u, t)
    local stats = R.jobs[u.kind]
    u.reload = sim.time + stats.cycle
    sim.shotId += 1
    table.insert(sim.shots, {
        id = sim.shotId,
        at = sim.time,
        source = u.id,
        kind = u.kind,
        x = u.x,
        z = u.z,
        tx = t.x,
        tz = t.z,
        drill = t.kind == "drill",
        siege = t.progress ~= nil,
    })
    if t.kind == "drill" then
        return
    end
    local damage = stats.damage
    if u.kind == "musketeer" and t.kind == "cavalry" then
        damage = 32
    elseif u.kind == "cavalry" and t.kind == "cannon" then
        damage = 46
    elseif u.kind == "cannon" then
        if t.progress then
            damage = 96
        end
        for _, p in sim.players do
            if not C.hostile(sim.players[u.owner], p) then
                continue
            end
            for _, v in p.units do
                if v ~= t and v.hp and R.dist(v.x, v.z, t.x, t.z) < 12 ^ 2 then
                    sim.damage[v] = (sim.damage[v] or 0) + 28
                end
            end
        end
    end
    sim.damage[t] = (sim.damage[t] or 0) + damage
end

local function aimPoint(t, u)
    if not t.progress then
        return t.x, t.z
    end
    local w, d = R.dimension(t.kind, t.rot)
    -- Odd-cell foundations are snapped to the positive side by Routes.reserve.
    local cx, cz = t.x + w % 16 / 2, t.z + d % 16 / 2
    return math.clamp(u.x, cx - w / 2, cx + w / 2), math.clamp(u.z, cz - d / 2, cz + d / 2)
end

function Battle.update(sim, n, u, stop, advance, dt)
    if not u.job then
        acquire(sim, n, u)
    end
    local t = u.target
    if not t then
        return
    end
    if
        not visible(sim, n, t)
        or (u.auto and R.dist(u.auto.x, u.auto.z, t.x, t.z) > math.max(32, R.jobs[u.kind].range) ^ 2)
    then
        stop(u)
        return
    end
    local stats = R.jobs[u.kind]
    local x, z = aimPoint(t, u)
    local inRange = R.dist(u.x, u.z, x, z) <= stats.range ^ 2
    if inRange and u.kind ~= "cannon" then
        -- End just outside a wall, because its footprint is itself blocked.
        local f = if t.progress then 0.98 else 1
        inRange = Routes.clear(sim.map.blocked, u.x, u.z, u.x + (x - u.x) * f, u.z + (z - u.z) * f)
    end
    if inRange then
        u.path = nil
        u.yaw = math.atan2(u.x - t.x, u.z - t.z)
        u.action = "attack"
        if sim.time + 1e-6 >= (u.reload or 0) then
            u.attackTime = u.attackTime or sim.time + (if u.kind == "cavalry" then 0.15 else 0.35)
            if sim.time + 1e-6 >= u.attackTime then
                strike(sim, u, t)
                u.attackTime = nil
                if t.kind == "drill" then
                    stop(u)
                end
            end
        end
        return
    end
    u.attackTime = nil
    local moved = not u.goal or R.dist(t.x, t.z, u.goal[1], u.goal[2]) > 8 ^ 2
    if (not u.path or moved) and sim.time >= (u.repath or 0) and sim.pathsLeft > 0 then
        sim.pathsLeft -= 1
        u.repath = sim.time + 0.6 + u.id % 4 * 0.1
        u.goal = { t.x, t.z }
        u.path = Routes.find(sim.map.blocked, u, t.x, t.z, if t.progress then t else nil, nil, 1800)
        if not u.path or #u.path == 0 then
            stop(u)
            return
        end
    end
    if u.path then
        u.action = "walk"
        advance(sim, u, dt)
    else
        u.action = "idle"
    end
end

function Battle.finish(sim)
    if not next(sim.damage) then
        return
    end
    for t, amount in sim.damage do
        t.hp = math.max(0, t.hp - amount)
        if t.hp == 0 then
            local n = sim.players[t.owner]
            local structures = t.progress ~= nil
            local list = if structures then n.buildings else n.units
            table.remove(list, table.find(list, t))
            if structures then
                Routes.reserve(sim.map.blocked, t, nil)
                sim.serial += 1
                if t.kind == "home" then
                    local cap = 15
                    for _, other in n.buildings do
                        if other.kind == "home" and other.progress == 1 then
                            cap += 5
                        end
                    end
                    n.cap = math.min(R.maxPopulation, cap)
                end
                C.notify(n, "Você perdeu uma construção (" .. R.houses[t.kind].label .. ").")
                for _, job in t.queue or {} do
                    n.cash += R.jobs[job.kind].cash
                    n.food += R.jobs[job.kind].food
                end
                if t.queue then
                    table.clear(t.queue)
                end
            end
        end
    end
end
return Battle
