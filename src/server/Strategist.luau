-- Skirmish players use ordinary orders, stockpiles, queues and line of sight.
-- This module has no access to the map's seed or list of spawn points.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local V = require(if script then script.Parent.Vision else "./Vision")
local C = require(if script then script.Parent.Conquest else "./Conquest")
local AI = {}

function AI.populate(sim)
    if sim.campaign then
        return
    end
    sim.campaign = true
    local used = {}
    for _, n in sim.players do
        used[n.flag[1]] = true
    end
    for j = 1, 2 do
        local color = if j == 1 then 2 else 6
        while used[color] do
            color = color % #R.colors + 1
        end
        used[color] = true
        local a = if sim.random then sim.random:NextInteger(1, #R.starts) else 4 * j
        local b = if sim.random then sim.random:NextInteger(1, #R.endings) else 3 * j
        local id = -100000 - j
        local n
        sim.spawningBot = true
        for offset = 0, 5 do
            n = sim:found(
                id,
                "IA",
                R.name(1 + (a - 1 + offset) % #R.starts, b),
                { color, 3, j + 1, j },
                1 + (a + j) % 4
            )
            if n then
                break
            end
        end
        sim.spawningBot = nil
        if not n then
            break
        end
        n.bot = {
            index = j,
            memory = {},
            tour = 0,
            nextScan = sim.time + j * 0.2,
            plan = 0,
            ready = sim.time + 155 + j * 35,
            nextWave = 0,
            squad = {},
            placed = 0,
        }
    end
end

-- Coarse public search pattern across the two banks. Scouts must actually
-- enter a frontier and see a capital before storing it as a possible objective.
local trail = { { -656, -624 }, { -480, 0 }, { -656, 624 }, { -104, 520 }, { 656, 624 }, { 480, 0 }, { 656, -624 }, {
    104,
    -520,
} }
local function explore(sim, n, bot, scout)
    if not scout or scout.job then
        return
    end
    for _ = 1, #trail do
        bot.tour += 1
        local dest = trail[1 + ((bot.index == 1 and bot.tour or -bot.tour) + bot.index * 2) % #trail]
        if R.dist(dest[1], dest[2], n.x, n.z) > 160 ^ 2 then
            sim:order(n, { op = "move", ids = { scout.id }, x = dest[1], z = dest[2] })
            return
        end
    end
end

local lots = {
    { 0, -56 },
    { -64, 0 },
    { 56, 0 },
    { 0, 56 },
    { -48, 72 },
    { -8, -96 },
    { -88, 0 },
    { 88, -32 },
    { 8, 96 },
    { 80, 0 },
    { -24, 56 },
    { -64, 24 },
    { 0, 104 },
    { -104, 0 },
    { 104, 0 },
    { 0, -104 },
}
local function build(sim, n, bot, u, kind)
    local cost = R.houses[kind]
    if n.cash < cost.cash or n.stock < cost.stock then
        return
    end
    local count = 0
    for _ = 1, #lots do
        local i = bot.placed % #lots + 1
        bot.placed += 1
        local offset = lots[i]
        local d = offset[1] ^ 2 + offset[2] ^ 2
        if (kind == "post") ~= (d >= 88 ^ 2) then
            continue
        end
        local err = sim:order(
            n,
            { op = "build", kind = kind, ids = { u.id }, x = n.x + offset[1], z = n.z + offset[2], rot = 0 }
        )
        if not err then
            return
        end
        count += 1
        if count >= 3 then
            return
        end
    end
end

local function gather(sim, n, u)
    local best, d = nil, 165 ^ 2
    for tile in n.view do
        for _, node in sim.map.groups[tile] do
            if node.left <= 0 then
                continue
            end
            local score = R.dist(u.x, u.z, node.x, node.z)
            if score < d and R.contains(n, node.x, node.z) then
                local cell = node.id
                for _, delta in { -1, 1, -R.side, R.side } do
                    if not sim.map.blocked[cell + delta] then
                        best, d = node, score
                        break
                    end
                end
            end
        end
    end
    if best then
        sim:order(n, { op = "gather", ids = { u.id }, id = best.id })
    end
end

local function economy(sim, n, bot, workers, army, threats)
    local buildings = {}
    local unfinished, fort, farm
    for _, b in n.buildings do
        buildings[b.kind] = true
        if b.progress < 1 then
            unfinished = b
        elseif b.kind == "barracks" then
            fort = b
        elseif b.kind == "farm" then
            farm = b
        end
    end
    local builder = workers[1]
    if builder and builder.job ~= "build" and builder.job ~= "drop" then
        if unfinished then
            sim:order(n, { op = "assist", id = unfinished.id, ids = { builder.id } })
        else
            for _, kind in { "barracks", "farm", "home", "post", "mill", "sawmill" } do
                if not buildings[kind] then
                    build(sim, n, bot, builder, kind)
                    break
                end
            end
        end
    end
    for i, w in workers do
        if i == 1 or w.job == "drop" or w.job == "farm" then
            continue
        end
        if farm and (i <= 3 or (i == 4 and n.food < 180)) then
            sim:order(n, { op = "assist", ids = { w.id }, id = farm.id })
        elseif not w.job and n.stock < 1200 then
            gather(sim, n, w)
        end
    end
    if #workers < 6 and #n.queue == 0 then
        sim:order(n, { op = "train", kind = "worker" })
    end
    local rate = if n.cash < 180 then 3 elseif n.stock < 180 or n.food < 170 then 1 else 2
    if rate ~= n.rate then
        sim:order(n, { op = "tax", kind = rate })
    end
    if not fort or #fort.queue > 0 or #army >= 9 then
        return
    end
    local count = { musketeer = 0, cannon = 0, cavalry = 0 }
    for _, u in army do
        count[u.kind] += 1
    end
    -- A field army adapts to the force currently visible, not the rival's
    -- private training queue. Keep an infantry core and at least one gun.
    local horse, guns = 0, 0
    for _, unit in threats do
        if unit.kind == "cavalry" then
            horse += 1
        elseif unit.kind == "cannon" then
            guns += 1
        end
    end
    local horseGoal = if guns > 1 then 4 elseif bot.index == 1 then 3 else 2
    local footGoal = if horse >= 2 then 6 else 4
    local kind = if count.musketeer < 2
        then "musketeer"
        elseif count.cavalry < 1 then "cavalry"
        elseif count.cannon < 1 then "cannon"
        elseif count.musketeer < footGoal then "musketeer"
        elseif count.cavalry < horseGoal then "cavalry"
        else "cannon"
    sim:order(n, { op = "train", id = fort.id, kind = kind })
end

local function choose(sim, n, bot, army)
    if sim.time < bot.nextWave or #army < 6 then
        return
    end
    -- Take one scouting lap before starting a war over the first city seen.
    -- This does not delay responding when the nation is already under attack.
    if not next(n.wars) and sim.time < n.founded + 265 then
        local surveyed = 0
        for _ in bot.memory do
            surveyed += 1
        end
        if surveyed < 2 then
            return
        end
    end
    local best, score = nil, math.huge
    for id, point in bot.memory do
        local p = sim.players[id]
        if not p or n.ally == id then
            continue
        end
        local hostile = C.hostile(n, p)
        if not hostile then
            if sim.time < bot.ready or sim.time - p.founded < 180 then
                continue
            end
            -- Avoid opening two simultaneous AI offensives against one player.
            local occupied = false
            for other in p.wars do
                if sim.players[other] and sim.players[other].bot then
                    occupied = true
                end
            end
            if occupied and not p.bot then
                continue
            end
            if p.bot and next(p.wars) and not n.ally and sim.time < bot.ready + 95 then
                continue
            end
        end
        -- Prefer exposed capitals. Reconsider a costly, unsuccessful front
        -- instead of repeating the same charge against a fortified rival.
        local d = R.dist(n.x, n.z, point.x, point.z)
            + point.defenders * 1050000
            + (if hostile then 0 else 1300000)
            + (if bot.lastTarget == id then 9500000 else 0)
        if d < score then
            best, score = p, d
        end
    end
    if not best then
        return
    end
    if not C.hostile(n, best) then
        C.declare(sim, n, best)
        bot.nextWave = sim.time + 22
        return
    end
    bot.target = best.id
    bot.start = sim.time
    bot.squad = {}
    local ids = {}
    for i, u in army do
        if i <= 2 then
            continue
        end
        bot.squad[u.id] = true
        table.insert(ids, u.id)
    end
    local point = bot.memory[best.id]
    sim:order(n, { op = "move", x = point.x, z = point.z, ids = ids })
end

local function command(sim, n, bot, army, threats)
    local target = bot.memory[bot.target]
    local homeThreat = false
    for _, e in threats do
        if R.dist(n.x, n.z, e.x, e.z) < 90 ^ 2 then
            homeThreat = true
            break
        end
    end
    local survivors = 0
    for _, u in army do
        if bot.squad[u.id] then
            survivors += 1
        end
    end
    local committed = false
    if target then
        for _, u in army do
            if bot.squad[u.id] and R.dist(u.x, u.z, target.x, target.z) < 40 ^ 2 then
                committed = true
                break
            end
        end
    end
    if bot.target and (not target or survivors < 3 or (homeThreat and not committed) or sim.time - bot.start > 225) then
        bot.losses = if bot.lastTarget == bot.target then (bot.losses or 0) + 1 else 1
        bot.lastTarget = bot.target
        bot.target, target = nil, nil
        bot.squad = {}
        -- Rebuild a reserve after repeated losses on the same front.
        bot.nextWave = sim.time + math.min(170, 38 + 60 * (bot.losses - 1))
    end
    if not target and not homeThreat then
        choose(sim, n, bot, army)
    end
    target = bot.memory[bot.target]
    local help = n.ally and sim.players[n.ally]
    -- The ally can signal its own capital under siege, never a hidden enemy.
    local distress = help and help.buildings[1].siege
    -- Outposts under pressure request local reinforcements. On offense,
    -- artillery may destroy the visible barracks producing defenders.
    local defend, fort, post
    for _, b in n.buildings do
        if b.kind == "post" and b.siege and not homeThreat then
            defend = b
            break
        end
    end
    if target then
        for _, b in sim.players[bot.target].buildings do
            if b.progress < 1 or not n.view[R.tile(b.x, b.z)] then
                continue
            end
            if b.kind == "barracks" then
                fort = b
            elseif b.kind == "post" and not post then
                for _, u in army do
                    if bot.squad[u.id] and R.dist(u.x, u.z, b.x, b.z) < 54 ^ 2 then
                        post = b
                        break
                    end
                end
            end
        end
    end
    local groups = {}
    for i, u in army do
        local away = target and bot.squad[u.id]
        local assist = not away and not homeThreat and distress and i > 2
        local dest = if away then (post or target) elseif assist then help elseif defend and i <= 2 then defend else n
        local hold = if dest.kind == "post" then 23 else 32
        local best, d = nil, math.huge
        for _, v in threats do
            local score = R.dist(u.x, u.z, v.x, v.z)
            if (score < 85 ^ 2 or R.dist(dest.x, dest.z, v.x, v.z) < 72 ^ 2 and score < 145 ^ 2) and score < d then
                best, d = v, score
            end
        end
        if not best and away and fort and u.kind == "cannon" and R.dist(u.x, u.z, fort.x, fort.z) < 100 ^ 2 then
            best = fort
        end
        if best then
            if u.target ~= best then
                sim:order(n, { op = "attack", ids = { u.id }, id = best.id })
            end
        elseif dest.kind == "post" and u.job == "move" and R.dist(u.x, u.z, dest.x, dest.z) <= hold ^ 2 then
            sim:order(n, { op = "stop", ids = { u.id } })
        elseif u.job ~= "attack" and R.dist(u.x, u.z, dest.x, dest.z) > hold ^ 2 then
            if u.job == "move" and u.goal and R.dist(u.goal[1], u.goal[2], dest.x, dest.z) < 48 ^ 2 then
                continue
            end
            groups[dest] = groups[dest] or {}
            table.insert(groups[dest], u.id)
        end
    end
    for point, ids in groups do
        sim:order(n, { op = "move", x = point.x, z = point.z, ids = ids })
    end
end

local function scan(sim, n, bot)
    n.view = V.sight(n)
    V.discover(sim, n)
    local threats = {}
    for id, p in sim.players do
        if n == p then
            continue
        end
        if n.contacts[id] and n.view[R.tile(p.x, p.z)] then
            local defenders = 0
            for _, v in p.units do
                if v.hp and n.view[R.tile(v.x, v.z)] and R.dist(v.x, v.z, p.x, p.z) < 96 ^ 2 then
                    defenders += 1
                end
            end
            bot.memory[id] = { x = p.x, z = p.z, defenders = defenders }
        end
        if C.hostile(n, p) then
            for _, v in p.units do
                if v.hp and n.view[R.tile(v.x, v.z)] then
                    table.insert(threats, v)
                end
            end
        end
    end
    local scout
    local army, workers = {}, {}
    for _, u in n.units do
        if u.kind == "worker" then
            table.insert(workers, u)
        elseif u.kind == "scout" then
            scout = u
        else
            table.insert(army, u)
        end
    end
    if sim.time >= bot.plan then
        bot.plan = sim.time + 2.4
        explore(sim, n, bot, scout)
        economy(sim, n, bot, workers, army, threats)
    end
    command(sim, n, bot, army, threats)
end

function AI.step(sim)
    for _, n in sim.players do
        local bot = n.bot
        if bot and sim.time >= bot.nextScan then
            bot.nextScan = sim.time + 0.5
            scan(sim, n, bot)
        end
    end
end
return AI
